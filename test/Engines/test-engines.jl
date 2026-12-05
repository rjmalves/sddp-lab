import SDDPlab: Engines

ENGINES_CONVERGENCE_DICT = Dict{String,Any}(
    "min_iterations" => 10,
    "max_iterations" => 128,
    "stopping_criteria" => Dict{String,Any}(
        "kind" => "IterationLimit",
        "params" => Dict{String,Any}("num_iterations" => 128),
    ),
)

ENGINES_RISK_MEASURE_DICT = Dict{String,Any}(
    "kind" => "CVaR", "params" => Dict{String,Any}("alpha" => 0.2, "lambda" => 0.9)
)

ENGINES_PARALLEL_SCHEME_DICT = Dict{String,Any}(
    "kind" => "Serial", "params" => Dict{String,Any}()
)

ENGINES_POLICY_DICT = Dict{String,Any}(
    "convergence" => ENGINES_CONVERGENCE_DICT,
    "risk_measure" => ENGINES_RISK_MEASURE_DICT,
    "parallel_scheme" => ENGINES_PARALLEL_SCHEME_DICT,
)

ENGINES_SIMULATION_DICT = Dict{String,Any}(
    "num_simulated_series" => 100, "parallel_scheme" => ENGINES_PARALLEL_SCHEME_DICT
)

ENGINES_PARAMS_DICT = Dict{String,Any}(
    "policy" => ENGINES_POLICY_DICT, "simulation" => ENGINES_SIMULATION_DICT
)

ENGINES_DICT = Dict{String,Any}(
    "engine" => Dict{String,Any}("kind" => "SDDPEngine", "params" => ENGINES_PARAMS_DICT)
)

ENGINES_OPTIONAL_SLOTS = Dict{String,Any}(
    "diagnostics" => Dict{String,Any}(
        "run_numerical_report" => true, "warn_threshold" => 1e4, "halt_threshold" => 1e8
    ),
    "solver" => Dict{String,Any}(
        "name" => "HiGHS", "attributes" => Dict{String,Any}("output_flag" => false)
    ),
    "modeling" => Dict{String,Any}(
        "inflow_non_negativity" => Dict{String,Any}(
            "kind" => "InflowPenalty",
            "params" => Dict{String,Any}("penalty_cost" => 100.0),
        ),
    ),
    "validation" => Dict{String,Any}(
        "num_simulations" => 50,
        "seed" => 99999,
        "branchings" => 20,
        "parallel_scheme" =>
            Dict{String,Any}("kind" => "Serial", "params" => Dict{String,Any}()),
    ),
    "debug" => Dict{String,Any}(
        "write_subproblems" => true,
        "subproblem_nodes" => [1, 2],
        "subproblem_format" => "lp",
        "deterministic_equivalent" => true,
        "det_equiv_time_limit" => 30,
    ),
)

@testset "engines-engine" begin
    @testset "engines-valid" begin
        d = deepcopy(ENGINES_DICT)
        engine = SDDPlab.Utils.__single_object_factory(
            Engines, d["engine"], Engines.Engine; label = "engine"
        )
        @test engine isa Engines.SDDPEngine
    end

    @testset "engines-missing-policy-key" begin
        d = deepcopy(ENGINES_DICT)
        delete!(d["engine"]["params"], "policy")
        @test_throws r"SDDPEngine - key 'policy' not found" SDDPlab.Utils.__single_object_factory(
            Engines, d["engine"], Engines.Engine; label = "engine"
        )
    end

    @testset "engines-missing-simulation-key" begin
        d = deepcopy(ENGINES_DICT)
        delete!(d["engine"]["params"], "simulation")
        @test_throws r"SDDPEngine - key 'simulation' not found" SDDPlab.Utils.__single_object_factory(
            Engines, d["engine"], Engines.Engine; label = "engine"
        )
    end

    @testset "engines-unrecognized-kind" begin
        d = deepcopy(ENGINES_DICT)
        d["engine"]["kind"] = "UnknownEngine"
        @test_throws r"engine - Kind \(UnknownEngine\) not recognized" SDDPlab.Utils.__single_object_factory(
            Engines, d["engine"], Engines.Engine; label = "engine"
        )
    end

    @testset "engines-kind-not-an-engine" begin
        d = deepcopy(ENGINES_DICT)
        d["engine"]["kind"] = "Serial"
        @test_throws r"engine - Kind \(Serial\) is not a" SDDPlab.Utils.__single_object_factory(
            Engines, d["engine"], Engines.Engine; label = "engine"
        )
    end

    @testset "sddp-engine-direct-missing-policy" begin
        params = deepcopy(ENGINES_PARAMS_DICT)
        delete!(params, "policy")
        @test_throws r"SDDPEngine - key 'policy' not found" Engines.SDDPEngine(params)
    end

    @testset "sddp-engine-direct-missing-simulation" begin
        params = deepcopy(ENGINES_PARAMS_DICT)
        delete!(params, "simulation")
        @test_throws r"SDDPEngine - key 'simulation' not found" Engines.SDDPEngine(params)
    end

    @testset "sddp-engine-minimal-input-gives-defaults" begin
        engine = Engines.SDDPEngine(deepcopy(ENGINES_PARAMS_DICT))
        @test engine.policy isa Engines.SDDPPolicyTaskDefinition
        @test engine.simulation isa Engines.SDDPSimulationTaskDefinition
        @test engine.diagnostics == Engines.DiagnosticsConfig(false, 1e6, 1e10)
        @test engine.solver.solver_name == "HiGHS"
        @test engine.solver.attributes == Dict{String,Any}()
        @test engine.inflow_non_negativity isa Engines.InflowNone
        @test isnothing(engine.validation)
        @test engine.debug.write_subproblems == false
        @test engine.debug.subproblem_nodes == Any[]
        @test engine.debug.subproblem_format == "mof"
        @test engine.debug.deterministic_equivalent == false
        @test engine.debug.det_equiv_time_limit == 60.0
    end

    @testset "sddp-engine-all-optional-slots-present" begin
        params = merge(deepcopy(ENGINES_PARAMS_DICT), deepcopy(ENGINES_OPTIONAL_SLOTS))
        engine = Engines.SDDPEngine(params)
        @test engine.diagnostics == Engines.DiagnosticsConfig(true, 1e4, 1e8)
        @test engine.solver.solver_name == "HiGHS"
        @test engine.solver.attributes == Dict{String,Any}("output_flag" => false)
        @test engine.inflow_non_negativity == Engines.InflowPenalty(100.0)
        @test engine.validation isa Engines.OutOfSampleValidation
        @test engine.validation.num_simulations == 50
        @test engine.validation.seed == 99999
        @test engine.validation.branchings == 20
        @test engine.debug.write_subproblems == true
        @test engine.debug.subproblem_nodes == Any[1, 2]
        @test engine.debug.subproblem_format == "lp"
        @test engine.debug.deterministic_equivalent == true
        @test engine.debug.det_equiv_time_limit == 30.0
    end

    @testset "sddp-engine-modeling-without-inflow-non-negativity" begin
        params = deepcopy(ENGINES_PARAMS_DICT)
        params["modeling"] = Dict{String,Any}()
        engine = Engines.SDDPEngine(params)
        @test engine.inflow_non_negativity isa Engines.InflowNone
    end

    @testset "sddp-engine-optional-slot-not-a-dict" begin
        for slot in ("diagnostics", "solver", "modeling", "validation", "debug")
            params = deepcopy(ENGINES_PARAMS_DICT)
            params[slot] = "not_a_dict"
            @test_throws Regex("SDDPEngine - Key '$slot' .* can't be converted") Engines.SDDPEngine(
                params
            )
        end
    end

    @testset "sddp-engine-inflow-non-negativity-not-a-dict" begin
        params = deepcopy(ENGINES_PARAMS_DICT)
        params["modeling"] = Dict{String,Any}("inflow_non_negativity" => "not_a_dict")
        @test_throws r"modeling - Key 'inflow_non_negativity' .* can't be converted" Engines.SDDPEngine(
            params
        )
    end

    @testset "sddp-engine-inflow-non-negativity-wrong-slot-kind" begin
        params = deepcopy(ENGINES_PARAMS_DICT)
        params["modeling"] = Dict{String,Any}(
            "inflow_non_negativity" =>
                Dict{String,Any}("kind" => "Serial", "params" => Dict{String,Any}()),
        )
        @test_throws r"inflow_non_negativity - Kind \(Serial\) is not a" Engines.SDDPEngine(
            params
        )
    end

    @testset "sddp-engine-malformed-slot-content" begin
        params = deepcopy(ENGINES_PARAMS_DICT)
        params["validation"] = Dict{String,Any}(
            "num_simulations" => -1,
            "seed" => 1,
            "branchings" => 1,
            "parallel_scheme" => deepcopy(ENGINES_PARALLEL_SCHEME_DICT),
        )
        @test_throws r"validation - num_simulations \(-1\) must be positive" Engines.SDDPEngine(
            params
        )
    end
end
