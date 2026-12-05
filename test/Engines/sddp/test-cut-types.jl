import SDDPlab: Engines

using SDDP: SDDP

SINGLE_CUT_DICT = Dict{String,Any}()
MULTI_CUT_DICT = Dict{String,Any}()
CUT_POLICY_DICT = Dict{String,Any}(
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
)

@testset "engines-sddp-cut-types" begin
    @testset "single-cut-valid" begin
        @test Engines.SingleCut(deepcopy(SINGLE_CUT_DICT)) isa Engines.SingleCut
    end

    @testset "multi-cut-valid" begin
        @test Engines.MultiCut(deepcopy(MULTI_CUT_DICT)) isa Engines.MultiCut
    end

    @testset "generate-cut-type-single" begin
        ct = Engines.generate_cut_type(Engines.SingleCut())
        @test ct === SDDP.SINGLE_CUT
        @test typeof(ct) === SDDP.CutType
    end

    @testset "generate-cut-type-multi" begin
        ct = Engines.generate_cut_type(Engines.MultiCut())
        @test ct === SDDP.MULTI_CUT
        @test typeof(ct) === SDDP.CutType
    end

    @testset "cut-type-kind-factory-single" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["cut_type"] = Dict{String,Any}(
            "kind" => "SingleCut", "params" => Dict{String,Any}()
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result isa Engines.SDDPPolicyTaskDefinition
        @test result.cut_type isa Engines.SingleCut
    end

    @testset "cut-type-kind-factory-multi" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["cut_type"] = Dict{String,Any}(
            "kind" => "MultiCut", "params" => Dict{String,Any}()
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result isa Engines.SDDPPolicyTaskDefinition
        @test result.cut_type isa Engines.MultiCut
    end

    @testset "cut-type-backward-compat-policy" begin
        result = Engines.SDDPPolicyTaskDefinition(deepcopy(CUT_POLICY_DICT))
        @test result isa Engines.SDDPPolicyTaskDefinition
        @test result.cut_type isa Engines.SingleCut
    end

    @testset "cut-type-invalid-kind" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["cut_type"] = Dict{String,Any}("kind" => "Bogus", "params" => Dict{String,Any}())
        @test_throws r"policy cut_type - Kind \(Bogus\) not recognized" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "cut-type-wrong-slot-kind" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["cut_type"] = Dict{String,Any}("kind" => "Serial", "params" => Dict{String,Any}())
        @test_throws r"policy cut_type - Kind \(Serial\) is not a" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "cut-type-non-dict-value" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["cut_type"] = 1
        @test_throws r"policy - Key 'cut_type' .* can't be converted" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-optional-slots-default" begin
        result = Engines.SDDPPolicyTaskDefinition(deepcopy(CUT_POLICY_DICT))
        @test result.sampling_scheme isa Engines.DefaultSampling
        @test result.duality_handler isa Engines.DefaultDuality
        @test result.forward_pass isa Engines.DefaultForwardPassStrategy
        @test result.scaling isa Engines.NoScaling
        @test result.logging == Engines.TrainingLogConfig("", 1, false, 1)
    end

    @testset "policy-valid-slots-in-struct-order" begin
        result = Engines.SDDPPolicyTaskDefinition(deepcopy(CUT_POLICY_DICT))
        @test result.convergence isa Engines.Convergence
        @test result.convergence.min_iterations == 10
        @test result.risk_measure isa Engines.Expectation
        @test result.parallel_scheme isa Engines.Serial
    end

    @testset "policy-logging-valid" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["logging"] = Dict{String,Any}("log_file" => "train.log", "print_level" => 2)
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result.logging == Engines.TrainingLogConfig("train.log", 1, false, 2)
    end

    @testset "policy-logging-invalid-params" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["logging"] = Dict{String,Any}("print_level" => 5)
        @test_throws r"TrainingLogConfig - print_level \(5\)" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-logging-non-dict-value" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["logging"] = 1
        @test_throws r"policy - Key 'logging' .* can't be converted" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-missing-convergence" begin
        d = deepcopy(CUT_POLICY_DICT)
        delete!(d, "convergence")
        @test_throws r"policy - key 'convergence' not found" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-convergence-error-keeps-label" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["convergence"]["max_iterations"] = 5
        @test_throws r"Convergence - max_iterations \(5\) must be >= min_iterations \(10\)" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-convergence-missing-key" begin
        d = deepcopy(CUT_POLICY_DICT)
        delete!(d["convergence"], "min_iterations")
        @test_throws r"Convergence - key 'min_iterations' not found" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-missing-risk-measure" begin
        d = deepcopy(CUT_POLICY_DICT)
        delete!(d, "risk_measure")
        @test_throws r"policy - key 'risk_measure' not found" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-risk-measure-invalid-kind" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["risk_measure"] = Dict{String,Any}(
            "kind" => "Bogus", "params" => Dict{String,Any}()
        )
        @test_throws r"policy risk_measure - Kind \(Bogus\) not recognized" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-risk-measure-wrong-slot-kind" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["risk_measure"] = Dict{String,Any}(
            "kind" => "SingleCut", "params" => Dict{String,Any}()
        )
        @test_throws r"policy risk_measure - Kind \(SingleCut\) is not a" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-risk-measure-non-dict-value" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["risk_measure"] = 1
        @test_throws r"policy - Key 'risk_measure' .* can't be converted" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-missing-parallel-scheme" begin
        d = deepcopy(CUT_POLICY_DICT)
        delete!(d, "parallel_scheme")
        @test_throws r"policy - key 'parallel_scheme' not found" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-parallel-scheme-invalid-kind" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["parallel_scheme"] = Dict{String,Any}(
            "kind" => "Bogus", "params" => Dict{String,Any}()
        )
        @test_throws r"policy parallel_scheme - Kind \(Bogus\) not recognized" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-parallel-scheme-wrong-slot-kind" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["parallel_scheme"] = Dict{String,Any}(
            "kind" => "SingleCut", "params" => Dict{String,Any}()
        )
        @test_throws r"policy parallel_scheme - Kind \(SingleCut\) is not a" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-parallel-scheme-non-dict-value" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["parallel_scheme"] = 1
        @test_throws r"policy - Key 'parallel_scheme' .* can't be converted" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "policy-first-failure-follows-struct-field-order" begin
        d = deepcopy(CUT_POLICY_DICT)
        d["convergence"]["max_iterations"] = 5
        d["risk_measure"]["kind"] = "Bogus"
        @test_throws r"Convergence - max_iterations" Engines.SDDPPolicyTaskDefinition(d)

        d = deepcopy(CUT_POLICY_DICT)
        d["risk_measure"]["kind"] = "Bogus"
        d["parallel_scheme"]["kind"] = "Bogus"
        @test_throws r"policy risk_measure - Kind \(Bogus\)" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end
end
