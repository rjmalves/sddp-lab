using SDDPlab: SDDPlab
using GLPK
using SDDP: SDDP
using Suppressor
using DataFrames

# End-to-end runs of the 1dtoy reference case: build -> train -> simulate -> save
# (and load a saved policy back). Parameters are loosened in test/fixtures.jl
# (3 branchings, 5 iterations, 5 simulated series) so the whole file runs quickly.
#
# Besides checking that every output exists, the simulated operation is checked
# against the physics of the case: load balance, water balance, bounds, state
# chaining between stages and cost composition. A model-building regression shows
# up here even if every file is still written.

const SIMULATION_OUTPUTS =
    ["operation_buses", "operation_thermals", "operation_hydros", "operation_system"]

# 1dtoy data (example/1dtoy/data/*.csv)
const TOY_LOAD = 75.0               # load.csv, bus 1, every stage
const TOY_DEFICIT_COST = 50.0       # buses.csv
const TOY_INITIAL_STORAGE = 83.2222 # hydros.csv
const TOY_MAX_STORAGE = 100.0
const TOY_MAX_TURBINED = 60.0       # max_generation / productivity (1.0)
const TOY_SPILLAGE_PENALTY = 1.0
const TOY_THERMAL_MAX = 15.0        # thermals.csv, both units
const TOY_NUM_STAGES = 4

# Simulation outputs are rounded to 2 decimals, so balances built from several
# rounded terms are compared with a small absolute tolerance.
const ATOL = 0.05

function __run_main(case_dir::String)
    e = CompositeException()
    has_errors = @suppress SDDPlab.main(case_dir, GLPK.Optimizer; e = e)
    return has_errors, e
end

__ext(format::String) = format == "ParquetFormat" ? ".parquet" : ".csv"

function __read_output(path::String, format::String)::DataFrame
    e = CompositeException()
    df = if format == "ParquetFormat"
        SDDPlab.Utils.read_parquet(path, e)
    else
        SDDPlab.Utils.read_csv(path, e)
    end
    @test length(e) == 0
    return df
end

"""
    __by_stage_scenario(df, variable)

Value of `variable` summed over entities, keyed by `(stage, scenario)`.
"""
function __by_stage_scenario(df::DataFrame, variable::String)::Dict{Tuple{Int,Int},Float64}
    rows = filter(r -> r["variable_name"] == variable, df)
    @test nrow(rows) > 0
    g = combine(groupby(rows, ["stage", "scenario"]), "value" => sum => "value")
    return Dict((r["stage"], r["scenario"]) => r["value"] for r in eachrow(g))
end

__values(df::DataFrame, variable::String) =
    filter(r -> r["variable_name"] == variable, df)[!, "value"]

function __test_operation_physics(buses, thermals, hydros, system)
    keys_ = [(t, s) for t in 1:TOY_NUM_STAGES for s in 1:FAST_NUM_SIMULATED_SERIES]

    thermal_gen = __by_stage_scenario(thermals, "THERMAL_GENERATION")
    thermal_cost = __by_stage_scenario(thermals, "THERMAL_GENERATION_COST")
    hydro_gen = __by_stage_scenario(hydros, "HYDRO_GENERATION")
    deficit = __by_stage_scenario(buses, "DEFICIT")
    storage_in = __by_stage_scenario(hydros, "STORAGE_IN")
    storage_out = __by_stage_scenario(hydros, "STORAGE_OUT")
    inflow = __by_stage_scenario(hydros, "INFLOW")
    outflow = __by_stage_scenario(hydros, "OUTFLOW")
    turbined = __by_stage_scenario(hydros, "TURBINED_FLOW")
    spillage = __by_stage_scenario(hydros, "SPILLAGE")
    stage_cost = __by_stage_scenario(system, "STAGE_COST")
    future_cost = __by_stage_scenario(system, "FUTURE_COST")
    total_cost = __by_stage_scenario(system, "TOTAL_COST")

    @testset "load-balance" begin
        # single bus, no lines: generation + deficit meets the load
        @test all(
            isapprox(thermal_gen[k] + hydro_gen[k] + deficit[k], TOY_LOAD; atol = ATOL)
            for k in keys_
        )
    end

    @testset "water-balance" begin
        @test all(
            isapprox(storage_out[k], storage_in[k] + inflow[k] - outflow[k]; atol = ATOL)
            for k in keys_
        )
        @test all(
            isapprox(outflow[k], turbined[k] + spillage[k]; atol = ATOL) for k in keys_
        )
    end

    @testset "bounds" begin
        @test all(-ATOL .<= __values(hydros, "STORAGE_OUT") .<= TOY_MAX_STORAGE + ATOL)
        @test all(-ATOL .<= __values(hydros, "TURBINED_FLOW") .<= TOY_MAX_TURBINED + ATOL)
        @test all(__values(hydros, "SPILLAGE") .>= -ATOL)
        @test all(__values(hydros, "INFLOW") .> 0.0)
        @test all(
            -ATOL .<= __values(thermals, "THERMAL_GENERATION") .<= TOY_THERMAL_MAX + ATOL
        )
        @test all(__values(buses, "DEFICIT") .>= -ATOL)
    end

    @testset "state-chaining" begin
        @test all(
            isapprox(storage_in[(1, s)], TOY_INITIAL_STORAGE; atol = ATOL) for
            s in 1:FAST_NUM_SIMULATED_SERIES
        )
        @test all(
            isapprox(storage_in[(t + 1, s)], storage_out[(t, s)]; atol = ATOL) for
            t in 1:(TOY_NUM_STAGES - 1), s in 1:FAST_NUM_SIMULATED_SERIES
        )
    end

    @testset "costs" begin
        # stage objective (src/System/systemdata.jl): thermal cost + deficit and
        # spillage penalties (the hydro min-generation slack is zero: min_generation = 0)
        @test all(
            isapprox(
                stage_cost[k],
                thermal_cost[k] +
                TOY_DEFICIT_COST * deficit[k] +
                TOY_SPILLAGE_PENALTY * spillage[k];
                atol = ATOL,
            ) for k in keys_
        )
        @test all(
            isapprox(total_cost[k], stage_cost[k] + future_cost[k]; atol = ATOL) for
            k in keys_
        )
        # nothing comes after the last stage
        @test all(
            future_cost[(TOY_NUM_STAGES, s)] == 0.0 for s in 1:FAST_NUM_SIMULATED_SERIES
        )
    end
end

function __test_outputs(case_dir::String, format::String)
    ext = __ext(format)
    policy_dir = joinpath(case_dir, "out", "policy")
    simulation_dir = joinpath(case_dir, "out", "simulation")

    cuts = __read_output(joinpath(policy_dir, "cuts" * ext), format)
    @test nrow(cuts) > 0
    @test "INTERCEPT" in cuts[!, "state_variable_name"]
    # 4-stage linear graph: the last stage has no future cost, hence no cuts
    @test Set(unique(cuts[!, "stage"])) == Set(1:(TOY_NUM_STAGES - 1))

    convergence = __read_output(joinpath(policy_dir, "convergence" * ext), format)
    @test nrow(convergence) == FAST_MAX_ITERATIONS
    @test issorted(convergence[!, "lower_bound"])
    @test convergence[end, "lower_bound"] > 0.0

    outputs = Dict(
        name => __read_output(joinpath(simulation_dir, name * ext), format) for
        name in SIMULATION_OUTPUTS
    )
    for name in SIMULATION_OUTPUTS
        df = outputs[name]
        @test Set(df[!, "scenario"]) == Set(1:FAST_NUM_SIMULATED_SERIES)
        @test Set(df[!, "stage"]) == Set(1:TOY_NUM_STAGES)
    end

    __test_operation_physics(
        outputs["operation_buses"],
        outputs["operation_thermals"],
        outputs["operation_hydros"],
        outputs["operation_system"],
    )

    @testset "bound-vs-simulation" begin
        # The lower bound must not exceed the simulated policy cost beyond the
        # sampling error of the (small) simulation.
        system = outputs["operation_system"]
        x = filter(r -> r["variable_name"] == "TOTAL_COST" && r["stage"] == 1, system)[
            !, "value"
        ]
        n = length(x)
        m = sum(x) / n
        s = sqrt(sum((x .- m) .^ 2) / (n - 1))
        @test convergence[end, "lower_bound"] <= m + 3 * s / sqrt(n)
    end

    return convergence
end

"""
    __bound_from_saved_cuts(case_dir, cuts_path, format)

Build a fresh 1dtoy policy, load the cuts saved on disk into it and return its
lower bound. If saving or loading cuts loses information, this differs from
the bound reached during training.
"""
function __bound_from_saved_cuts(case_dir::String, cuts_path::String, format::String)
    cuts = __read_output(cuts_path, format)
    return __with_case_dir(case_dir) do
        e = CompositeException()
        entrypoint = SDDPlab.Inputs.Entrypoint("main.jsonc", GLPK.Optimizer, e)
        @test length(e) == 0
        policy = SDDPlab.Tasks.__build_model(
            SDDPlab.Inputs.get_files(entrypoint), GLPK.Optimizer
        )
        @suppress SDDPlab.Tasks.__load_external_cuts!(policy, cuts)
        return SDDP.calculate_bound(policy)
    end
end

@testset "e2e-1dtoy" begin
    @testset "train-and-simulate-$format" for format in ["ParquetFormat", "CSVFormat"]
        case_dir = __setup_1dtoy_case(;
            tasks = [
                _create_echo_dict(; save = true),
                _fast_policy_task(; format = format),
                _fast_simulation_task(; format = format),
            ],
        )
        has_errors, e = __run_main(case_dir)
        @test !has_errors
        @test length(e) == 0
        @test isfile(joinpath(case_dir, "out", "echo", "tasks.jsonc"))
        convergence = __test_outputs(case_dir, format)

        @testset "saved-cuts-reproduce-bound" begin
            cuts_path = joinpath(case_dir, "out", "policy", "cuts" * __ext(format))
            bound = __bound_from_saved_cuts(case_dir, cuts_path, format)
            @test isapprox(bound, convergence[end, "lower_bound"]; rtol = 1e-6)
        end

        @testset "simulate-loaded-policy" begin
            # Reuse the policy saved above, simulating into a fresh directory
            __write_1dtoy_tasks(
                case_dir,
                [
                    _fast_simulation_task(;
                        format = format, load = true, path = "out/simulation_loaded"
                    ),
                ],
            )
            has_errors, e = __run_main(case_dir)
            @test !has_errors
            @test length(e) == 0
            loaded_dir = joinpath(case_dir, "out", "simulation_loaded")
            loaded = Dict(
                name => __read_output(joinpath(loaded_dir, name * __ext(format)), format)
                for name in SIMULATION_OUTPUTS
            )
            # Same physics must hold when operating with the loaded cuts
            __test_operation_physics(
                loaded["operation_buses"],
                loaded["operation_thermals"],
                loaded["operation_hydros"],
                loaded["operation_system"],
            )
            # A policy with the saved cuts must have a non-zero future cost
            # in the first stage; an untrained model would report zero.
            system = loaded["operation_system"]
            future_cost = filter(
                r -> r["variable_name"] == "FUTURE_COST" && r["stage"] == 1, system
            )
            @test all(future_cost[!, "value"] .> 0.0)
        end
    end

    @testset "missing-policy-file" begin
        case_dir = __setup_1dtoy_case(;
            tasks = [_fast_simulation_task(; load = true, policy_path = "out/policy")],
        )
        mkpath(joinpath(case_dir, "out", "policy"))
        has_errors, e = __run_main(case_dir)
        @test has_errors
        @test __has_error(e, "cuts.parquet not found")
        @test !isdir(joinpath(case_dir, "out", "simulation"))
    end

    @testset "invalid-input-dir" begin
        e = CompositeException()
        empty_dir = mktempdir()
        has_errors = @suppress SDDPlab.main(empty_dir, GLPK.Optimizer; e = e)
        @test has_errors
        @test __has_error(e, "main.jsonc not found")
    end

    @testset "policy-variants" begin
        # Build the inputs once and train cheap policies directly through the
        # task API, covering every risk measure and stopping criterion.
        case_dir = __setup_1dtoy_case(; tasks = [_fast_policy_task()])
        __with_case_dir(case_dir) do
            e = CompositeException()
            entrypoint = SDDPlab.Inputs.Entrypoint("main.jsonc", GLPK.Optimizer, e)
            @test entrypoint !== nothing
            artifacts = Vector{SDDPlab.Tasks.TaskArtifact}([
                SDDPlab.Tasks.InputsArtifact(
                    SDDPlab.Inputs.get_path(entrypoint),
                    SDDPlab.Inputs.get_files(entrypoint),
                    SDDPlab.Inputs.get_optimizer(entrypoint),
                ),
            ])

            function train(risk_measure, stopping_criteria)
                d = _fast_policy_task(;
                    max_iterations = 2,
                    risk_measure = risk_measure,
                    stopping_criteria = stopping_criteria,
                )
                task = SDDPlab.Tasks.Policy(d["params"], e)
                @test task !== nothing
                a = @suppress SDDPlab.Tasks.run_task(task, artifacts, e)
                @test a isa SDDPlab.Tasks.PolicyArtifact
                @test length(e) == 0
                return a.policy.most_recent_training_results.log
            end

            iteration_limit =
                __kind_params("IterationLimit", Dict{String,Any}("num_iterations" => 2))

            @testset "risk-measures" begin
                bounds = Dict{String,Float64}()
                for (kind, params) in [
                    ("Expectation", Dict{String,Any}()),
                    ("WorstCase", Dict{String,Any}()),
                    ("AVaR", Dict{String,Any}("alpha" => 0.5)),
                    ("CVaR", Dict{String,Any}("alpha" => 0.5, "lambda" => 0.5)),
                ]
                    log = train(__kind_params(kind, params), iteration_limit)
                    @test length(log) == 2
                    bounds[kind] = log[end].bound
                end
                # The risk measure must reach SDDP.jl: the more risk-averse, the
                # higher the risk-adjusted bound. CVaR here mixes expectation
                # and AVaR(0.5), so it sits between them.
                @test bounds["Expectation"] < bounds["CVaR"]
                @test bounds["CVaR"] < bounds["AVaR"]
                @test bounds["AVaR"] <= bounds["WorstCase"]
            end

            @testset "stopping-criteria-$(s["kind"])" for s in [
                __kind_params("TimeLimit", Dict{String,Any}("time_seconds" => 60)),
                __kind_params(
                    "LowerBoundStability",
                    Dict{String,Any}("threshold" => 0.05, "num_iterations" => 2),
                ),
            ]
                log = train(__kind_params("Expectation"), s)
                # training stops by itself, never beyond max_iterations
                @test 1 <= length(log) <= 2
                @test log[end].bound > 0.0
            end
        end
    end
end
