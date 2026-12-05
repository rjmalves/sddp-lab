import SDDPlab: Engines

using SDDP: SDDP

DEFAULT_DUALITY_DICT = Dict{String,Any}()
CONTINUOUS_CONIC_DICT = Dict{String,Any}()
STRENGTHENED_CONIC_DICT = Dict{String,Any}()
LAGRANGIAN_DICT = Dict{String,Any}()

BANDIT_DICT = Dict{String,Any}(
    "handlers" => Any[
        Dict{String,Any}(
            "kind" => "ContinuousConicDualityHandler", "params" => Dict{String,Any}()
        ),
        Dict{String,Any}(
            "kind" => "StrengthenedConicDualityHandler", "params" => Dict{String,Any}()
        ),
    ],
)

DUALITY_POLICY_DICT = Dict{String,Any}(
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

@testset "engines-sddp-duality-handlers" begin
    @testset "default-duality-valid" begin
        d = deepcopy(DEFAULT_DUALITY_DICT)
        @test Engines.DefaultDuality(d) isa Engines.DefaultDuality
    end

    @testset "continuous-conic-duality-valid" begin
        d = deepcopy(CONTINUOUS_CONIC_DICT)
        @test Engines.ContinuousConicDualityHandler(d) isa
            Engines.ContinuousConicDualityHandler
    end

    @testset "strengthened-conic-duality-valid" begin
        d = deepcopy(STRENGTHENED_CONIC_DICT)
        @test Engines.StrengthenedConicDualityHandler(d) isa
            Engines.StrengthenedConicDualityHandler
    end

    @testset "lagrangian-duality-valid" begin
        d = deepcopy(LAGRANGIAN_DICT)
        @test Engines.LagrangianDualityHandler(d) isa Engines.LagrangianDualityHandler
    end

    @testset "bandit-duality-valid" begin
        d = deepcopy(BANDIT_DICT)
        result = Engines.BanditDualityHandler(d)
        @test result isa Engines.BanditDualityHandler
        @test length(result.handlers) == 2
        @test result.handlers[1] isa Engines.ContinuousConicDualityHandler
        @test result.handlers[2] isa Engines.StrengthenedConicDualityHandler
    end

    @testset "bandit-duality-insufficient-handlers" begin
        d = deepcopy(BANDIT_DICT)
        pop!(d["handlers"])
        @test_throws r"BanditDualityHandler - must have at least 2 handlers" Engines.BanditDualityHandler(
            d
        )
    end

    @testset "bandit-duality-empty-handlers" begin
        d = deepcopy(BANDIT_DICT)
        empty!(d["handlers"])
        @test_throws r"BanditDualityHandler - must have at least 2 handlers" Engines.BanditDualityHandler(
            d
        )
    end

    @testset "bandit-duality-missing-handlers-key" begin
        d = deepcopy(BANDIT_DICT)
        delete!(d, "handlers")
        @test_throws r"BanditDualityHandler - key 'handlers' not found" Engines.BanditDualityHandler(
            d
        )
    end

    @testset "bandit-duality-invalid-inner-kind" begin
        d = deepcopy(BANDIT_DICT)
        d["handlers"][2]["kind"] = "Bogus"
        @test_throws r"BanditDualityHandler handlers\[2\] - Kind \(Bogus\) not recognized" Engines.BanditDualityHandler(
            d
        )
    end

    @testset "bandit-duality-inner-not-duality-handler" begin
        d = deepcopy(BANDIT_DICT)
        d["handlers"][1]["kind"] = "SingleCut"
        @test_throws r"BanditDualityHandler handlers\[1\] - Kind \(SingleCut\) is not a" Engines.BanditDualityHandler(
            d
        )
    end

    @testset "bandit-duality-count-checked-before-handlers" begin
        d = deepcopy(BANDIT_DICT)
        pop!(d["handlers"])
        d["handlers"][1]["kind"] = "Bogus"
        @test_throws r"BanditDualityHandler - must have at least 2 handlers" Engines.BanditDualityHandler(
            d
        )
    end

    @testset "generate-duality-handler-continuous-conic" begin
        handler = Engines.generate_duality_handler(Engines.ContinuousConicDualityHandler())
        @test handler isa SDDP.AbstractDualityHandler
        @test typeof(handler) <: SDDP.ContinuousConicDuality
    end

    @testset "generate-duality-handler-strengthened-conic" begin
        handler = Engines.generate_duality_handler(
            Engines.StrengthenedConicDualityHandler()
        )
        @test handler isa SDDP.AbstractDualityHandler
        @test typeof(handler) <: SDDP.StrengthenedConicDuality
    end

    @testset "generate-duality-handler-lagrangian" begin
        handler = Engines.generate_duality_handler(Engines.LagrangianDualityHandler())
        @test handler isa SDDP.AbstractDualityHandler
        @test typeof(handler) <: SDDP.LagrangianDuality
    end

    @testset "generate-duality-handler-bandit" begin
        bandit = Engines.BanditDualityHandler(
            Engines.DualityHandler[
                Engines.ContinuousConicDualityHandler(),
                Engines.StrengthenedConicDualityHandler(),
            ],
        )
        handler = Engines.generate_duality_handler(bandit)
        @test handler isa SDDP.AbstractDualityHandler
        @test typeof(handler) <: SDDP.BanditDuality
    end

    @testset "duality-handler-kind-factory-continuous-conic" begin
        d = deepcopy(DUALITY_POLICY_DICT)
        d["duality_handler"] = Dict{String,Any}(
            "kind" => "ContinuousConicDualityHandler", "params" => Dict{String,Any}()
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result isa Engines.SDDPPolicyTaskDefinition
        @test result.duality_handler isa Engines.ContinuousConicDualityHandler
    end

    @testset "duality-handler-kind-factory-strengthened-conic" begin
        d = deepcopy(DUALITY_POLICY_DICT)
        d["duality_handler"] = Dict{String,Any}(
            "kind" => "StrengthenedConicDualityHandler", "params" => Dict{String,Any}()
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result.duality_handler isa Engines.StrengthenedConicDualityHandler
    end

    @testset "duality-handler-kind-factory-lagrangian" begin
        d = deepcopy(DUALITY_POLICY_DICT)
        d["duality_handler"] = Dict{String,Any}(
            "kind" => "LagrangianDualityHandler", "params" => Dict{String,Any}()
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result.duality_handler isa Engines.LagrangianDualityHandler
    end

    @testset "duality-handler-kind-factory-bandit" begin
        d = deepcopy(DUALITY_POLICY_DICT)
        d["duality_handler"] = Dict{String,Any}(
            "kind" => "BanditDualityHandler", "params" => deepcopy(BANDIT_DICT)
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result.duality_handler isa Engines.BanditDualityHandler
        @test length(result.duality_handler.handlers) == 2
    end

    @testset "duality-handler-kind-factory-default" begin
        d = deepcopy(DUALITY_POLICY_DICT)
        d["duality_handler"] = Dict{String,Any}(
            "kind" => "DefaultDuality", "params" => Dict{String,Any}()
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result.duality_handler isa Engines.DefaultDuality
    end

    @testset "duality-handler-backward-compat-policy" begin
        result = Engines.SDDPPolicyTaskDefinition(deepcopy(DUALITY_POLICY_DICT))
        @test result isa Engines.SDDPPolicyTaskDefinition
        @test result.duality_handler isa Engines.DefaultDuality
    end

    @testset "duality-handler-invalid-kind" begin
        d = deepcopy(DUALITY_POLICY_DICT)
        d["duality_handler"] = Dict{String,Any}(
            "kind" => "NonExistentDuality", "params" => Dict{String,Any}()
        )
        @test_throws r"policy duality_handler - Kind \(NonExistentDuality\) not recognized" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "duality-handler-wrong-slot-kind" begin
        d = deepcopy(DUALITY_POLICY_DICT)
        d["duality_handler"] = Dict{String,Any}(
            "kind" => "SingleCut", "params" => Dict{String,Any}()
        )
        @test_throws r"policy duality_handler - Kind \(SingleCut\) is not a" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "duality-handler-non-dict-value" begin
        d = deepcopy(DUALITY_POLICY_DICT)
        d["duality_handler"] = 1
        @test_throws r"policy - Key 'duality_handler' .* can't be converted" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "duality-handler-invalid-params-keep-kind-label" begin
        d = deepcopy(DUALITY_POLICY_DICT)
        bandit = deepcopy(BANDIT_DICT)
        pop!(bandit["handlers"])
        d["duality_handler"] = Dict{String,Any}(
            "kind" => "BanditDualityHandler", "params" => bandit
        )
        @test_throws r"BanditDualityHandler - must have at least 2 handlers" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end
end
