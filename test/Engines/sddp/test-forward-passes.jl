import SDDPlab: Engines

using SDDP: SDDP

DEFAULT_FORWARD_PASS_DICT = Dict{String,Any}()
REVISITING_FORWARD_PASS_DICT = Dict{String,Any}("period" => 5)
RISK_ADJUSTED_FORWARD_PASS_DICT = Dict{String,Any}()
REGULARIZED_FORWARD_PASS_DICT = Dict{String,Any}("rho" => 0.1)
FORWARD_PASS_POLICY_DICT = Dict{String,Any}(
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

@testset "engines-sddp-forward-passes" begin
    @testset "default-forward-pass-valid" begin
        result = Engines.DefaultForwardPassStrategy(deepcopy(DEFAULT_FORWARD_PASS_DICT))
        @test result isa Engines.DefaultForwardPassStrategy
    end

    @testset "revisiting-forward-pass-valid" begin
        result = Engines.RevisitingForwardPassStrategy(
            deepcopy(REVISITING_FORWARD_PASS_DICT)
        )
        @test result isa Engines.RevisitingForwardPassStrategy
        @test result.period == 5
    end

    @testset "revisiting-forward-pass-invalid-period-zero" begin
        d = deepcopy(REVISITING_FORWARD_PASS_DICT)
        d["period"] = 0
        @test_throws r"RevisitingForwardPassStrategy - period \(0\) must be positive" Engines.RevisitingForwardPassStrategy(
            d
        )
    end

    @testset "revisiting-forward-pass-invalid-period-negative" begin
        d = deepcopy(REVISITING_FORWARD_PASS_DICT)
        d["period"] = -3
        @test_throws r"RevisitingForwardPassStrategy - period \(-3\) must be positive" Engines.RevisitingForwardPassStrategy(
            d
        )
    end

    @testset "revisiting-forward-pass-missing-period" begin
        d = deepcopy(REVISITING_FORWARD_PASS_DICT)
        delete!(d, "period")
        @test_throws r"RevisitingForwardPassStrategy - key 'period' not found" Engines.RevisitingForwardPassStrategy(
            d
        )
    end

    @testset "risk-adjusted-forward-pass-valid" begin
        result = Engines.RiskAdjustedForwardPassStrategy(
            deepcopy(RISK_ADJUSTED_FORWARD_PASS_DICT)
        )
        @test result isa Engines.RiskAdjustedForwardPassStrategy
    end

    @testset "regularized-forward-pass-valid" begin
        result = Engines.RegularizedForwardPassStrategy(
            deepcopy(REGULARIZED_FORWARD_PASS_DICT)
        )
        @test result isa Engines.RegularizedForwardPassStrategy
        @test result.rho == 0.1
    end

    @testset "regularized-forward-pass-invalid-rho-zero" begin
        d = deepcopy(REGULARIZED_FORWARD_PASS_DICT)
        d["rho"] = 0
        @test_throws r"RegularizedForwardPassStrategy - rho \(0\) must be positive" Engines.RegularizedForwardPassStrategy(
            d
        )
    end

    @testset "regularized-forward-pass-invalid-rho-negative" begin
        d = deepcopy(REGULARIZED_FORWARD_PASS_DICT)
        d["rho"] = -0.5
        @test_throws r"RegularizedForwardPassStrategy - rho \(-0\.5\) must be positive" Engines.RegularizedForwardPassStrategy(
            d
        )
    end

    @testset "regularized-forward-pass-missing-rho" begin
        d = deepcopy(REGULARIZED_FORWARD_PASS_DICT)
        delete!(d, "rho")
        @test_throws r"RegularizedForwardPassStrategy - key 'rho' not found" Engines.RegularizedForwardPassStrategy(
            d
        )
    end

    @testset "generate-forward-pass-default" begin
        fp = Engines.generate_forward_pass(Engines.DefaultForwardPassStrategy())
        @test fp isa SDDP.AbstractForwardPass
        @test typeof(fp) === SDDP.DefaultForwardPass
    end

    @testset "generate-forward-pass-revisiting" begin
        fp = Engines.generate_forward_pass(Engines.RevisitingForwardPassStrategy(5))
        @test fp isa SDDP.AbstractForwardPass
        @test typeof(fp) === SDDP.RevisitingForwardPass
        @test fp.period == 5
    end

    @testset "generate-forward-pass-risk-adjusted" begin
        fp = Engines.generate_forward_pass(Engines.RiskAdjustedForwardPassStrategy())
        @test fp isa SDDP.AbstractForwardPass
        @test typeof(fp) <: SDDP.RiskAdjustedForwardPass
    end

    @testset "generate-forward-pass-regularized" begin
        fp = Engines.generate_forward_pass(Engines.RegularizedForwardPassStrategy(0.1))
        @test fp isa SDDP.AbstractForwardPass
        @test typeof(fp) <: SDDP.RegularizedForwardPass
    end

    @testset "forward-pass-kind-factory-default" begin
        d = deepcopy(FORWARD_PASS_POLICY_DICT)
        d["forward_pass"] = Dict{String,Any}(
            "kind" => "DefaultForwardPassStrategy", "params" => Dict{String,Any}()
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result isa Engines.SDDPPolicyTaskDefinition
        @test result.forward_pass isa Engines.DefaultForwardPassStrategy
    end

    @testset "forward-pass-kind-factory-revisiting" begin
        d = deepcopy(FORWARD_PASS_POLICY_DICT)
        d["forward_pass"] = Dict{String,Any}(
            "kind" => "RevisitingForwardPassStrategy",
            "params" => Dict{String,Any}("period" => 10),
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result.forward_pass isa Engines.RevisitingForwardPassStrategy
        @test result.forward_pass.period == 10
    end

    @testset "forward-pass-kind-factory-risk-adjusted" begin
        d = deepcopy(FORWARD_PASS_POLICY_DICT)
        d["forward_pass"] = Dict{String,Any}(
            "kind" => "RiskAdjustedForwardPassStrategy", "params" => Dict{String,Any}()
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result.forward_pass isa Engines.RiskAdjustedForwardPassStrategy
    end

    @testset "forward-pass-kind-factory-regularized" begin
        d = deepcopy(FORWARD_PASS_POLICY_DICT)
        d["forward_pass"] = Dict{String,Any}(
            "kind" => "RegularizedForwardPassStrategy",
            "params" => Dict{String,Any}("rho" => 0.25),
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result.forward_pass isa Engines.RegularizedForwardPassStrategy
        @test result.forward_pass.rho == 0.25
    end

    @testset "forward-pass-backward-compat-policy" begin
        result = Engines.SDDPPolicyTaskDefinition(deepcopy(FORWARD_PASS_POLICY_DICT))
        @test result isa Engines.SDDPPolicyTaskDefinition
        @test result.forward_pass isa Engines.DefaultForwardPassStrategy
    end

    @testset "forward-pass-invalid-kind" begin
        d = deepcopy(FORWARD_PASS_POLICY_DICT)
        d["forward_pass"] = Dict{String,Any}(
            "kind" => "NonExistentForwardPass", "params" => Dict{String,Any}()
        )
        @test_throws r"policy forward_pass - Kind \(NonExistentForwardPass\) not recognized" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "forward-pass-wrong-slot-kind" begin
        d = deepcopy(FORWARD_PASS_POLICY_DICT)
        d["forward_pass"] = Dict{String,Any}(
            "kind" => "SingleCut", "params" => Dict{String,Any}()
        )
        @test_throws r"policy forward_pass - Kind \(SingleCut\) is not a" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "forward-pass-non-dict-value" begin
        d = deepcopy(FORWARD_PASS_POLICY_DICT)
        d["forward_pass"] = 1
        @test_throws r"policy - Key 'forward_pass' .* can't be converted" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "forward-pass-invalid-params-keep-kind-label" begin
        d = deepcopy(FORWARD_PASS_POLICY_DICT)
        d["forward_pass"] = Dict{String,Any}(
            "kind" => "RevisitingForwardPassStrategy",
            "params" => Dict{String,Any}("period" => 0),
        )
        @test_throws r"RevisitingForwardPassStrategy - period \(0\) must be positive" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end
end
