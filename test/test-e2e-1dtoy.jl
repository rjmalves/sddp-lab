# End-to-end run of the 1dtoy example on a small budget: train, save and reload the
# policy, simulate, and check that the saved operation is physically consistent.
#
# 1dtoy: one bus (load 75 MW, deficit cost 50), one hydro (UHE1: productivity 1,
# initial storage 83.2222, storage in [0, 100], generation in [0, 60], spillage
# penalty 1) and two thermals (UTE1/UTE2: [0, 15] MW, cost 5 and 10).

import SDDPlab: Engines, Utils
using HiGHS: HiGHS
using Suppressor

const SDDP = Engines.SDDP

const TOY_LOAD = 75.0
const TOY_DEFICIT_COST = 50.0
const TOY_INITIAL_STORAGE = 83.2222
const TOY_MAX_STORAGE = 100.0
const TOY_MAX_HYDRO_GENERATION = 60.0
const TOY_SPILLAGE_PENALTY = 1.0
const TOY_THERMAL_COSTS = Dict(1 => 5.0, 2 => 10.0)
const TOY_THERMAL_MAX = 15.0

const E2E_ITERATIONS = 5
const E2E_SIMULATIONS = 20
# Saved outputs are rounded to 2 decimals
const ATOL = 0.05

# A copy of `study` with a small training/simulation budget and the given risk measure
# and stopping criteria (the 1dtoy main.jsonc runs 128 iterations with CVaR).
function __e2e_study(
    study;
    risk_measure = Engines.Expectation(),
    max_iterations = E2E_ITERATIONS,
    stopping_criteria = Engines.IterationLimit(max_iterations),
    num_sims = E2E_SIMULATIONS,
    scaling = Engines.NoScaling(),
)
    policy = Engines.SDDPPolicyTaskDefinition(
        Engines.Convergence(1, max_iterations, [stopping_criteria]),
        risk_measure,
        Engines.Serial(),
        Engines.DefaultSampling(),
        Engines.DefaultDuality(),
        Engines.DefaultForwardPassStrategy(),
        Engines.SingleCut(),
        scaling,
        Engines.TrainingLogConfig("", 1, false, 1),
    )
    simulation = Engines.SDDPSimulationTaskDefinition(
        num_sims, Engines.Serial(), Engines.DefaultSampling()
    )
    engine = Engines.SDDPEngine(
        policy,
        simulation,
        Engines.DiagnosticsConfig(false, 1e6, 1e10),
        Engines.SolverConfig("HiGHS", Dict{String,Any}()),
        Engines.InflowNone(),
        nothing,
        Engines.DebugConfig(false, Any[], "mof", false, 60.0),
    )
    return SDDPlab.Study(study.inputs, engine)
end

__read_dir(dir) = @suppress SDDPlab.read_study(dir)
__read_toy_study() = __read_dir(example_dir)

function __train(study)
    model = SDDPlab.build(study, HiGHS.Optimizer)
    artifact = SDDPlab.train(study, model)
    return model, artifact
end

__training_log(artifact) = artifact.policy.most_recent_training_results.log

function __read_output(dir, name, format)
    file = joinpath(dir, name * SDDPlab.get_extension(format))
    @test isfile(file)
    return if format isa SDDPlab.CSVFormat
        Utils.read_csv(file)
    else
        Engines.DataFrames.DataFrame(SDDPlab.Lab.Parquet.read_parquet(file))
    end
end

# (variable, entity_id, stage, scenario) => value, plus stage => duration in hours
function __operation_table(dfs)
    values = Dict{Tuple{String,Int,Int,Int},Float64}()
    hours = Dict{Int,Float64}()
    for df in dfs
        for (v, id, t, s, x, h) in zip(
            df.variable_name,
            df.entity_id,
            df.stage,
            df.scenario,
            df.value,
            df.block_duration_hours,
        )
            values[(v, id, t, s)] = x
            hours[t] = h
        end
    end
    return values, hours
end

function __test_operation_physics(dir, format)
    names = [
        "operation_hydros", "operation_thermals", "operation_buses", "operation_system"
    ]
    dfs = [__read_output(dir, n, format) for n in names]
    op, hours = __operation_table(dfs)
    stages = sort(collect(keys(hours)))
    scenarios = 1:E2E_SIMULATIONS
    last_stage = maximum(stages)
    v(name, t, s, id = 1) = op[(name, id, t, s)]
    thermal_gen(t, s) = sum(v("THERMAL_GENERATION", t, s, id) for id in 1:2)

    @testset "shape" begin
        @test stages == collect(1:length(stages))
        @test length(stages) >= 3
        @test all(df -> sort(unique(df.scenario)) == collect(scenarios), dfs)
        @test all(h -> 24 * 28 <= h <= 24 * 31, values(hours))
    end

    @testset "load-balance" begin
        @test all(
            isapprox(
                thermal_gen(t, s) + v("HYDRO_GENERATION", t, s) + v("DEFICIT", t, s),
                TOY_LOAD;
                atol = 3 * ATOL,
            ) for t in stages for s in scenarios
        )
    end

    @testset "water-balance" begin
        # STORAGE_OUT = STORAGE_IN + 0.0036 * hours * (INFLOW - OUTFLOW)
        @test all(
            isapprox(
                v("STORAGE_OUT", t, s),
                v("STORAGE_IN", t, s) +
                HM3_PER_M3S_HOUR * hours[t] * (v("INFLOW", t, s) - v("OUTFLOW", t, s));
                atol = 4 * ATOL,
            ) for t in stages for s in scenarios
        )
        @test all(
            isapprox(
                v("OUTFLOW", t, s),
                v("TURBINED_FLOW", t, s) + v("SPILLAGE", t, s);
                atol = 2 * ATOL,
            ) for t in stages for s in scenarios
        )
        # productivity 1.0
        @test all(
            isapprox(v("HYDRO_GENERATION", t, s), v("TURBINED_FLOW", t, s); atol = ATOL) for
            t in stages for s in scenarios
        )
    end

    @testset "bounds" begin
        @test all(
            -ATOL <= v("STORAGE_OUT", t, s) <= TOY_MAX_STORAGE + ATOL for t in stages for
            s in scenarios
        )
        @test all(
            -ATOL <= v("HYDRO_GENERATION", t, s) <= TOY_MAX_HYDRO_GENERATION + ATOL for
            t in stages for s in scenarios
        )
        @test all(v("SPILLAGE", t, s) >= -ATOL for t in stages for s in scenarios)
        @test all(v("DEFICIT", t, s) >= -ATOL for t in stages for s in scenarios)
        @test all(
            -ATOL <= v("THERMAL_GENERATION", t, s, id) <= TOY_THERMAL_MAX + ATOL for
            t in stages for s in scenarios for id in 1:2
        )
    end

    @testset "state-chaining" begin
        @test all(
            isapprox(v("STORAGE_IN", 1, s), TOY_INITIAL_STORAGE; atol = ATOL) for
            s in scenarios
        )
        @test all(
            isapprox(v("STORAGE_IN", t + 1, s), v("STORAGE_OUT", t, s); atol = ATOL) for
            t in stages[1:(end - 1)] for s in scenarios
        )
    end

    @testset "costs" begin
        # STAGE_COST = hours * (sum(cost * thermal) + deficit_cost * deficit
        #                       + spillage_penalty * spillage)
        expected_stage_cost(t, s) =
            hours[t] * (
                sum(
                    TOY_THERMAL_COSTS[id] * v("THERMAL_GENERATION", t, s, id) for id in 1:2
                ) +
                TOY_DEFICIT_COST * v("DEFICIT", t, s) +
                TOY_SPILLAGE_PENALTY * v("SPILLAGE", t, s)
            )
        # Rounding each operation value to 2 decimals moves the cost by at most
        # hours * (5 + 10 + 50 + 1) * 0.005
        @test all(
            isapprox(
                v("STAGE_COST", t, s),
                expected_stage_cost(t, s);
                atol = hours[t] * 66 * 0.005 + 1,
            ) for t in stages for s in scenarios
        )
        @test all(
            isapprox(
                v("TOTAL_COST", t, s),
                v("STAGE_COST", t, s) + v("FUTURE_COST", t, s);
                atol = 3 * ATOL,
            ) for t in stages for s in scenarios
        )
        @test all(
            isapprox(v("FUTURE_COST", last_stage, s), 0.0; atol = ATOL) for s in scenarios
        )
        @test all(
            isapprox(
                v("THERMAL_GENERATION_COST", t, s, id),
                TOY_THERMAL_COSTS[id] * v("THERMAL_GENERATION", t, s, id);
                atol = 10 * ATOL,
            ) for t in stages for s in scenarios for id in 1:2
        )
    end

    return op
end

function __test_policy_outputs(dir, format)
    cuts = __read_output(dir, "cuts", format)
    @test "INTERCEPT" in cuts.state_variable_name
    @test "STORAGE" in cuts.state_variable_name
    convergence = __read_output(dir, "convergence", format)
    @test convergence.iteration == collect(1:E2E_ITERATIONS)
    # The lower bound is not required to be non-decreasing: SDDP.jl's default cut
    # selection may delete a cut that the bound computation needed, so the bound can drop
    # between iterations (seen in about 1 of 10 trainings of the 1dtoy). The final bound
    # is checked against the simulation (bound-vs-simulation) and against the saved cuts
    # (saved-cuts-reproduce-bound).
    @test all(convergence.lower_bound .> 0)
    return convergence
end

function __mean_std(x)
    n = length(x)
    m = sum(x) / n
    return m, sqrt(sum((x .- m) .^ 2) / (n - 1))
end

@testset "e2e-1dtoy" begin
    @testset "train-and-simulate-$(nameof(typeof(format)))" for format in (
        SDDPlab.ParquetFormat(), SDDPlab.CSVFormat()
    )
        study = __e2e_study(__read_toy_study())
        out = mktempdir()
        model, policy = @suppress __train(study)
        trained_bound = SDDP.calculate_bound(model.policy_graph)
        @suppress begin
            SDDPlab.save_policy(study, policy, out, format)
            SDDPlab.save_simulation(study, SDDPlab.simulate(study, model), out, format)
        end

        convergence = __test_policy_outputs(out, format)
        op = __test_operation_physics(out, format)

        @testset "bound-vs-simulation" begin
            # Risk-neutral lower bound <= expected policy cost (sum of the stage costs),
            # up to the sampling error of the mean
            stages = sort(unique(t for (_, _, t, _) in keys(op)))
            policy_cost = [
                sum(op[("STAGE_COST", 1, t, s)] for t in stages) for s in 1:E2E_SIMULATIONS
            ]
            m, sd = __mean_std(policy_cost)
            @test convergence.lower_bound[end] <= m + 3 * sd / sqrt(E2E_SIMULATIONS) + ATOL
        end

        @testset "saved-cuts-reproduce-bound" begin
            loaded = SDDPlab.build(study, HiGHS.Optimizer)
            @test @suppress SDDPlab.load_policy(study, loaded, out, format)
            @test SDDP.calculate_bound(loaded.policy_graph) ≈ trained_bound rtol = 1e-6
        end

        @testset "simulate-loaded-policy" begin
            loaded = SDDPlab.build(study, HiGHS.Optimizer)
            sim_out = mktempdir()
            @suppress begin
                SDDPlab.load_policy(study, loaded, out, format)
                SDDPlab.save_simulation(
                    study, SDDPlab.simulate(study, loaded), sim_out, format
                )
            end
            op_loaded = __test_operation_physics(sim_out, format)
            @test all(op_loaded[("FUTURE_COST", 1, 1, s)] > 0 for s in 1:E2E_SIMULATIONS)
        end
    end

    @testset "missing-policy-file" begin
        study = __e2e_study(__read_toy_study())
        model = SDDPlab.build(study, HiGHS.Optimizer)
        @test_throws "cuts.parquet not found" @suppress SDDPlab.load_policy(
            study, model, mktempdir(), SDDPlab.ParquetFormat()
        )
    end

    @testset "invalid-input-dir" begin
        cwd = pwd()
        @test_throws "main.jsonc not found" @suppress SDDPlab.read_study(mktempdir())
        @test pwd() == cwd
    end

    @testset "policy-variants" begin
        base = __read_toy_study()

        @testset "risk-measures" begin
            # The order only holds once the bounds have converged: with 2 iterations
            # AVaR(0.2) could still be below CVaR. The 1dtoy bounds are stable from about
            # 10 iterations on (about 0.1 s of training per measure).
            function bound(rm)
                study = __e2e_study(base; risk_measure = rm, max_iterations = 10)
                _, artifact = @suppress __train(study)
                return __training_log(artifact)[end].bound
            end
            expectation = bound(Engines.Expectation())
            cvar = bound(Engines.CVaR(0.2, 0.5))
            avar = bound(Engines.AVaR(0.2))
            worst = bound(Engines.WorstCase())
            @test expectation < cvar < avar <= worst
        end

        @testset "stopping-criteria-$(nameof(typeof(sc)))" for sc in (
            Engines.TimeLimit(3600), Engines.LowerBoundStability(1e9, 1)
        )
            study = __e2e_study(base; max_iterations = 2, stopping_criteria = sc)
            _, artifact = @suppress __train(study)
            @test 1 <= length(__training_log(artifact)) <= 2
        end
    end

    @testset "physics-in-memory" begin
        # Same invariants checked on the in-memory simulation (unrounded), for the
        # 1dtoy and for variants that exercise lines, blocks and the AR process
        function run_case(dir; kwargs...)
            study = __e2e_study(__read_dir(dir); kwargs...)
            model, _ = @suppress __train(study)
            return study, @suppress SDDPlab.simulate(study, model)
        end

        @testset "1dtoy" begin
            __check_physics(run_case(example_dir)...)
        end

        @testset "two-buses-with-line" begin
            study, sim = run_case(__two_bus_toy(; load2 = 20.0, capacity = 30.0))
            __check_physics(study, sim)
            # Bus 2 has no generation: its load is met through the line (or deficit)
            net = [d[:NET_EXCHANGE][1, 1] for s in sim.simulations for d in s]
            @test all(net .>= -1e-6)
            @test any(net .> 1.0)
        end

        @testset "parallel-blocks" begin
            __check_physics(run_case(__blocks_toy())...)
        end

        @testset "per-stage-blocks" begin
            __check_physics(run_case(__per_stage_blocks_toy(; block_loads = true))...)
        end

        @testset "autoregressive-inflow" begin
            study, sim = run_case(__ar_toy())
            __check_physics(study, sim)
            # The inflow follows the AR process, not the 1dtoy LogNormal: it varies
            inflows = [d[:INFLOW][1] for s in sim.simulations for d in s]
            @test length(unique(round.(inflows; digits = 6))) > 1
        end

        @testset "autoscaling" begin
            __check_physics(run_case(example_dir; scaling = Engines.AutoScaling())...)
        end
    end
end
