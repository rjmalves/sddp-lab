import SDDPlab: Engines
using HiGHS: HiGHS
import MathOptInterface as MOI

SOLVER_CONFIG_DICT = Dict{String,Any}(
    "name" => "HiGHS", "attributes" => Dict{String,Any}("output_flag" => false)
)
SOLVER_ENGINE_PARAMS = Dict{String,Any}(
    "policy" => Dict{String,Any}(
        "convergence" => Dict{String,Any}(
            "min_iterations" => 10,
            "max_iterations" => 128,
            "stopping_criteria" => Dict{String,Any}(
                "kind" => "IterationLimit",
                "params" => Dict{String,Any}("num_iterations" => 128),
            ),
        ),
        "risk_measure" =>
            Dict{String,Any}("kind" => "Expectation", "params" => Dict{String,Any}()),
        "parallel_scheme" =>
            Dict{String,Any}("kind" => "Serial", "params" => Dict{String,Any}()),
    ),
    "simulation" => Dict{String,Any}(
        "num_simulated_series" => 100,
        "parallel_scheme" =>
            Dict{String,Any}("kind" => "Serial", "params" => Dict{String,Any}()),
    ),
)

@testset "engines-sddp-solver" begin
    # -----------------------------------------------------------------------
    # SolverConfig JSONC parsing
    # -----------------------------------------------------------------------
    @testset "solver-config-valid-name-and-attributes" begin
        result = Engines.SolverConfig(deepcopy(SOLVER_CONFIG_DICT))
        @test result isa Engines.SolverConfig
        @test result.solver_name == "HiGHS"
        @test result.attributes == Dict{String,Any}("output_flag" => false)
    end

    @testset "solver-config-valid-name-only-no-attributes" begin
        d = deepcopy(SOLVER_CONFIG_DICT)
        delete!(d, "attributes")
        result = Engines.SolverConfig(d)
        @test result isa Engines.SolverConfig
        @test result.solver_name == "HiGHS"
        @test result.attributes == Dict{String,Any}()
    end

    @testset "solver-config-missing-name-rejected" begin
        d = deepcopy(SOLVER_CONFIG_DICT)
        delete!(d, "name")
        @test_throws r"SolverConfig - key 'name' not found" Engines.SolverConfig(d)
    end

    @testset "solver-config-empty-name-rejected" begin
        d = deepcopy(SOLVER_CONFIG_DICT)
        d["name"] = ""
        @test_throws r"SolverConfig - name \(\) must be non-empty" Engines.SolverConfig(d)
    end

    @testset "solver-config-invalid-attributes-type-rejected" begin
        d = deepcopy(SOLVER_CONFIG_DICT)
        d["attributes"] = "not_a_dict"
        @test_throws r"SolverConfig - Key 'attributes' \(not_a_dict\) can't be converted" Engines.SolverConfig(
            d
        )
    end

    # -----------------------------------------------------------------------
    # create_optimizer
    # -----------------------------------------------------------------------
    @testset "create-optimizer-highs-default" begin
        config = Engines.SolverConfig("HiGHS", Dict{String,Any}())
        factory = Engines.create_optimizer(config)
        @test factory isa Function
        opt = factory()
        @test opt isa HiGHS.Optimizer
    end

    @testset "create-optimizer-highs-with-attributes" begin
        config = Engines.SolverConfig("HiGHS", Dict{String,Any}("output_flag" => false))
        factory = Engines.create_optimizer(config)
        opt = factory()
        @test opt isa HiGHS.Optimizer
        val = MOI.get(opt, MOI.RawOptimizerAttribute("output_flag"))
        @test val == false
    end

    @testset "create-optimizer-unsupported-solver" begin
        config = Engines.SolverConfig("UnknownSolver", Dict{String,Any}())
        @test_throws r"Unsupported solver: UnknownSolver\. Supported solvers: HiGHS, GLPK" Engines.create_optimizer(
            config
        )
    end

    # -----------------------------------------------------------------------
    # SDDPEngine construction with and without solver key (dict-based)
    # -----------------------------------------------------------------------
    @testset "sddp-engine-without-solver-key-defaults" begin
        result = Engines.SDDPEngine(deepcopy(SOLVER_ENGINE_PARAMS))
        @test result.solver.solver_name == "HiGHS"
        @test result.solver.attributes == Dict{String,Any}()
    end

    @testset "sddp-engine-with-solver-key" begin
        params = deepcopy(SOLVER_ENGINE_PARAMS)
        params["solver"] = deepcopy(SOLVER_CONFIG_DICT)
        result = Engines.SDDPEngine(params)
        @test result.solver.solver_name == "HiGHS"
        @test result.solver.attributes == Dict{String,Any}("output_flag" => false)
    end

    @testset "sddp-engine-solver-not-a-dict" begin
        params = deepcopy(SOLVER_ENGINE_PARAMS)
        params["solver"] = "not_a_dict"
        @test_throws r"SDDPEngine - Key 'solver' .* can't be converted" Engines.SDDPEngine(
            params
        )
    end

    @testset "sddp-engine-solver-malformed-content" begin
        params = deepcopy(SOLVER_ENGINE_PARAMS)
        params["solver"] = Dict{String,Any}("attributes" => Dict{String,Any}())
        @test_throws r"SolverConfig - key 'name' not found" Engines.SDDPEngine(params)
    end

    # -----------------------------------------------------------------------
    # SDDPEngine direct struct construction with solver
    # -----------------------------------------------------------------------
    @testset "sddp-engine-direct-construction-with-solver" begin
        convergence = Engines.Convergence(10, 128, [Engines.IterationLimit(128)])
        policy = Engines.SDDPPolicyTaskDefinition(
            convergence,
            Engines.Expectation(),
            Engines.Serial(),
            Engines.DefaultSampling(),
            Engines.DefaultDuality(),
            Engines.DefaultForwardPassStrategy(),
            Engines.SingleCut(),
            Engines.NoScaling(),
            Engines.TrainingLogConfig("", 1, false, 1),
        )
        simulation = Engines.SDDPSimulationTaskDefinition(
            100, Engines.Serial(), Engines.DefaultSampling()
        )
        diag = Engines.DiagnosticsConfig(false, 1e6, 1e10)
        solver = Engines.SolverConfig("HiGHS", Dict{String,Any}("output_flag" => false))
        engine = Engines.SDDPEngine(
            policy,
            simulation,
            diag,
            solver,
            Engines.InflowNone(),
            nothing,
            Engines.DebugConfig(false, Any[], "mof", false, 60.0),
        )
        @test engine.solver.solver_name == "HiGHS"
        @test engine.solver.attributes == Dict{String,Any}("output_flag" => false)
    end
end
