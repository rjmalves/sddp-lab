import SDDPlab: Engines
using SDDP: SDDP
using JuMP: JuMP
using HiGHS: HiGHS

DIAGNOSTICS_CONFIG_DICT = Dict{String,Any}(
    "run_numerical_report" => true, "warn_threshold" => 1e6, "halt_threshold" => 1e10
)
DEBUG_CONFIG_DICT = Dict{String,Any}(
    "write_subproblems" => true,
    "subproblem_nodes" => [1, 2],
    "subproblem_format" => "lp",
    "deterministic_equivalent" => true,
    "det_equiv_time_limit" => 30,
)
DIAGNOSTICS_ENGINE_PARAMS = Dict{String,Any}(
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

@testset "engines-sddp-diagnostics" begin
    # -----------------------------------------------------------------------
    # DiagnosticsConfig JSONC parsing
    # -----------------------------------------------------------------------
    @testset "diagnostics-config-valid" begin
        result = Engines.DiagnosticsConfig(deepcopy(DIAGNOSTICS_CONFIG_DICT))
        @test result isa Engines.DiagnosticsConfig
        @test result.run_numerical_report == true
        @test result.warn_threshold == 1e6
        @test result.halt_threshold == 1e10
    end

    @testset "diagnostics-config-disabled" begin
        d = deepcopy(DIAGNOSTICS_CONFIG_DICT)
        d["run_numerical_report"] = false
        result = Engines.DiagnosticsConfig(d)
        @test result isa Engines.DiagnosticsConfig
        @test result.run_numerical_report == false
    end

    @testset "diagnostics-config-halt-lt-warn-rejected" begin
        d = deepcopy(DIAGNOSTICS_CONFIG_DICT)
        d["warn_threshold"] = 10.0
        d["halt_threshold"] = 1.0
        @test_throws r"DiagnosticsConfig - halt_threshold \(1\.0\) must be >= warn_threshold \(10\.0\)" Engines.DiagnosticsConfig(
            d
        )
    end

    @testset "diagnostics-config-missing-key" begin
        d = deepcopy(DIAGNOSTICS_CONFIG_DICT)
        delete!(d, "halt_threshold")
        @test_throws r"DiagnosticsConfig - key 'halt_threshold' not found" Engines.DiagnosticsConfig(
            d
        )
    end

    @testset "diagnostics-config-negative-threshold-rejected" begin
        d = deepcopy(DIAGNOSTICS_CONFIG_DICT)
        d["warn_threshold"] = -1.0
        @test_throws r"DiagnosticsConfig - warn_threshold \(-1\.0\) must be positive" Engines.DiagnosticsConfig(
            d
        )
    end

    # -----------------------------------------------------------------------
    # DebugConfig and TrainingLogConfig direct construction
    # -----------------------------------------------------------------------
    @testset "debug-config-empty-dict-defaults" begin
        result = Engines.DebugConfig(Dict{String,Any}())
        @test result isa Engines.DebugConfig
        @test result.write_subproblems == false
        @test result.subproblem_nodes == Any[]
        @test result.subproblem_format == "mof"
        @test result.deterministic_equivalent == false
        @test result.det_equiv_time_limit == 60.0
    end

    @testset "debug-config-typed-nodes-converted" begin
        d = deepcopy(DEBUG_CONFIG_DICT)
        result = Engines.DebugConfig(d)
        @test result isa Engines.DebugConfig
        @test result.write_subproblems == true
        @test result.subproblem_nodes == Any[1, 2]
        @test result.subproblem_format == "lp"
        @test result.deterministic_equivalent == true
        @test result.det_equiv_time_limit == 30.0
    end

    @testset "debug-config-invalid-format-rejected" begin
        d = deepcopy(DEBUG_CONFIG_DICT)
        d["subproblem_format"] = "xml"
        @test_throws r"DebugConfig - subproblem_format \(xml\) must be one of: mof, lp, mps" Engines.DebugConfig(
            d
        )
    end

    @testset "debug-config-non-vector-nodes-rejected" begin
        d = deepcopy(DEBUG_CONFIG_DICT)
        d["subproblem_nodes"] = 5
        @test_throws r"DebugConfig - Key 'subproblem_nodes' \(5\) can't be converted" Engines.DebugConfig(
            d
        )
    end

    @testset "training-log-config-empty-dict-defaults" begin
        result = Engines.TrainingLogConfig(Dict{String,Any}())
        @test result isa Engines.TrainingLogConfig
        @test result.log_file == ""
        @test result.log_frequency == 1
        @test result.log_every_iteration == false
        @test result.print_level == 1
    end

    # -----------------------------------------------------------------------
    # SDDPEngine construction with and without diagnostics key
    # -----------------------------------------------------------------------
    @testset "sddp-engine-without-diagnostics-key" begin
        result = Engines.SDDPEngine(deepcopy(DIAGNOSTICS_ENGINE_PARAMS))
        @test result.diagnostics.run_numerical_report == false
        @test result.diagnostics.warn_threshold == 1e6
        @test result.diagnostics.halt_threshold == 1e10
    end

    @testset "sddp-engine-with-diagnostics-key" begin
        params = deepcopy(DIAGNOSTICS_ENGINE_PARAMS)
        params["diagnostics"] = Dict{String,Any}(
            "run_numerical_report" => true, "warn_threshold" => 1e4, "halt_threshold" => 1e8
        )
        result = Engines.SDDPEngine(params)
        @test result.diagnostics.run_numerical_report == true
        @test result.diagnostics.warn_threshold == 1e4
        @test result.diagnostics.halt_threshold == 1e8
    end

    @testset "sddp-engine-diagnostics-not-a-dict" begin
        params = deepcopy(DIAGNOSTICS_ENGINE_PARAMS)
        params["diagnostics"] = "not_a_dict"
        @test_throws r"SDDPEngine - Key 'diagnostics' .* can't be converted" Engines.SDDPEngine(
            params
        )
    end

    @testset "sddp-engine-diagnostics-malformed-content" begin
        params = deepcopy(DIAGNOSTICS_ENGINE_PARAMS)
        params["diagnostics"] = Dict{String,Any}(
            "run_numerical_report" => true,
            "warn_threshold" => 10.0,
            "halt_threshold" => 1.0,
        )
        @test_throws r"DiagnosticsConfig - halt_threshold \(1\.0\) must be >= warn_threshold \(10\.0\)" Engines.SDDPEngine(
            params
        )
    end

    # -----------------------------------------------------------------------
    # run_diagnostics function behavior
    # -----------------------------------------------------------------------
    @testset "run-diagnostics-disabled-returns-true" begin
        config = Engines.DiagnosticsConfig(false, 1e6, 1e10)
        # When diagnostics is disabled, the model is never inspected
        model = SDDP.LinearPolicyGraph(;
            stages = 2, lower_bound = 0.0, optimizer = HiGHS.Optimizer
        ) do sp, t
            JuMP.@variable(sp, 0 <= x <= 10, SDDP.State, initial_value = 5)
            SDDP.@stageobjective(sp, x.out)
        end
        @test Engines.run_diagnostics(model, config) == true
    end

    @testset "run-diagnostics-enabled-basic-model" begin
        config = Engines.DiagnosticsConfig(true, 1e6, 1e10)
        model = SDDP.LinearPolicyGraph(;
            stages = 2, lower_bound = 0.0, optimizer = HiGHS.Optimizer
        ) do sp, t
            JuMP.@variable(sp, 0 <= x <= 100, SDDP.State, initial_value = 50)
            JuMP.@variable(sp, 0 <= u <= 50)
            JuMP.@constraint(sp, x.out == x.in - u)
            SDDP.@stageobjective(sp, u)
        end
        result = Engines.run_diagnostics(model, config)
        @test result == true
    end

    @testset "run-diagnostics-halt-on-extreme-ratio" begin
        # Build a model with extreme coefficient ranges to trigger halt
        config = Engines.DiagnosticsConfig(true, 1e2, 1e4)
        model = SDDP.LinearPolicyGraph(;
            stages = 2, lower_bound = 0.0, optimizer = HiGHS.Optimizer
        ) do sp, t
            JuMP.@variable(sp, 0 <= x <= 1e8, SDDP.State, initial_value = 1e4)
            JuMP.@variable(sp, 0 <= u <= 1e-2)
            JuMP.@constraint(sp, x.out == x.in - 1e6 * u)
            SDDP.@stageobjective(sp, 1e-4 * u)
        end
        result = Engines.run_diagnostics(model, config)
        # With such extreme coefficients and tight thresholds, halt should trigger
        @test result == false
    end

    @testset "run-diagnostics-warn-but-no-halt" begin
        # Build a model with moderate coefficient ranges: triggers warn but not halt
        config = Engines.DiagnosticsConfig(true, 1e2, 1e20)
        model = SDDP.LinearPolicyGraph(;
            stages = 2, lower_bound = 0.0, optimizer = HiGHS.Optimizer
        ) do sp, t
            JuMP.@variable(sp, 0 <= x <= 1e6, SDDP.State, initial_value = 1e3)
            JuMP.@variable(sp, 0 <= u <= 50)
            JuMP.@constraint(sp, x.out == x.in - u)
            SDDP.@stageobjective(sp, u)
        end
        result = Engines.run_diagnostics(model, config)
        # Should warn but still return true (no halt)
        @test result == true
    end
end
