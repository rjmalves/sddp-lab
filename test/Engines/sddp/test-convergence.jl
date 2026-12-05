import SDDPlab: Engines

CONVERGENCE_DICT = Dict{String,Any}(
    "min_iterations" => 10,
    "max_iterations" => 100,
    "stopping_criteria" => Dict{String,Any}(
        "kind" => "LowerBoundStability",
        "params" => Dict{String,Any}("threshold" => 0.05, "num_iterations" => 5),
    ),
)

CONVERGENCE_MULTI_DICT = Dict{String,Any}(
    "min_iterations" => 10,
    "max_iterations" => 100,
    "stopping_criteria" => Any[
        Dict{String,Any}(
            "kind" => "IterationLimit",
            "params" => Dict{String,Any}("num_iterations" => 50),
        ),
        Dict{String,Any}(
            "kind" => "LowerBoundStability",
            "params" => Dict{String,Any}("threshold" => 0.05, "num_iterations" => 5),
        ),
    ],
)

CONVERGENCE_CHAIN_DICT = Dict{String,Any}(
    "min_iterations" => 10,
    "max_iterations" => 200,
    "stopping_criteria" => Dict{String,Any}(
        "kind" => "StoppingChain",
        "params" => Dict{String,Any}(
            "rules" => Any[
                Dict{String,Any}(
                    "kind" => "IterationLimit",
                    "params" => Dict{String,Any}("num_iterations" => 100),
                ),
                Dict{String,Any}(
                    "kind" => "LowerBoundStability",
                    "params" => Dict{String,Any}(
                        "threshold" => 0.05, "num_iterations" => 10
                    ),
                ),
            ],
        ),
    ),
)

@testset "engines-sddp-convergence" begin
    @testset "convergence-valid" begin
        c = Engines.Convergence(deepcopy(CONVERGENCE_DICT))
        @test c isa Engines.Convergence
        @test c.min_iterations == 10
        @test c.max_iterations == 100
    end

    @testset "convergence-invalid-min_iterations" begin
        d = deepcopy(CONVERGENCE_DICT)
        d["min_iterations"] = -10
        @test_throws r"Convergence - min_iterations \(-10\) must be positive" Engines.Convergence(
            d
        )
    end

    @testset "convergence-invalid-max_iterations" begin
        d = deepcopy(CONVERGENCE_DICT)
        d["max_iterations"] = -5
        @test_throws r"Convergence - max_iterations \(-5\) must be positive" Engines.Convergence(
            d
        )
    end

    @testset "convergence-max-below-min-iterations" begin
        d = deepcopy(CONVERGENCE_DICT)
        d["max_iterations"] = 5
        @test_throws r"Convergence - max_iterations \(5\) must be >= min_iterations \(10\)" Engines.Convergence(
            d
        )
    end

    @testset "convergence-invalid-stopping_criteria" begin
        d = deepcopy(CONVERGENCE_DICT)
        d["stopping_criteria"] = Dict{String,Any}(
            "kind" => "LowerBoundStability",
            "params" => Dict{String,Any}("threshold" => -0.05, "num_iterations" => 5),
        )
        @test_throws r"LowerBoundStability - threshold \(-0\.05\) must be in" Engines.Convergence(
            d
        )
    end

    @testset "convergence-missing-stopping-criteria" begin
        d = deepcopy(CONVERGENCE_DICT)
        delete!(d, "stopping_criteria")
        @test_throws r"Convergence - key 'stopping_criteria' not found" Engines.Convergence(
            d
        )
    end

    @testset "convergence-unrecognized-stopping-criteria-kind" begin
        d = deepcopy(CONVERGENCE_DICT)
        d["stopping_criteria"] = Dict{String,Any}(
            "kind" => "UnknownCriteria", "params" => Dict{String,Any}()
        )
        @test_throws r"stopping_criteria - Kind \(UnknownCriteria\) not recognized" Engines.Convergence(
            d
        )
    end

    @testset "convergence-wrong-slot-kind-single" begin
        d = deepcopy(CONVERGENCE_DICT)
        d["stopping_criteria"] = Dict{String,Any}(
            "kind" => "CVaR", "params" => Dict{String,Any}("alpha" => 0.2, "lambda" => 0.5)
        )
        @test_throws r"stopping_criteria - Kind \(CVaR\) is not a" Engines.Convergence(d)
    end

    @testset "convergence-wrong-slot-kind-in-vector" begin
        d = deepcopy(CONVERGENCE_MULTI_DICT)
        d["stopping_criteria"][2] = Dict{String,Any}(
            "kind" => "CVaR", "params" => Dict{String,Any}("alpha" => 0.2, "lambda" => 0.5)
        )
        @test_throws r"stopping_criteria\[2\] - Kind \(CVaR\) is not a" Engines.Convergence(
            d
        )
    end

    @testset "convergence-equal-min-max-iterations" begin
        d = deepcopy(CONVERGENCE_DICT)
        d["min_iterations"] = 50
        d["max_iterations"] = 50
        c = Engines.Convergence(d)
        @test c isa Engines.Convergence
        @test c.min_iterations == c.max_iterations == 50
    end

    @testset "convergence-single-stopping-criteria-is-vector" begin
        c = Engines.Convergence(deepcopy(CONVERGENCE_DICT))
        @test c.stopping_criteria isa Vector{Engines.StoppingCriteria}
        @test length(c.stopping_criteria) == 1
        @test c.stopping_criteria[1] isa Engines.LowerBoundStability
    end

    @testset "convergence-multiple-stopping-criteria" begin
        c = Engines.Convergence(deepcopy(CONVERGENCE_MULTI_DICT))
        @test c.stopping_criteria isa Vector{Engines.StoppingCriteria}
        @test length(c.stopping_criteria) == 2
        @test c.stopping_criteria[1] isa Engines.IterationLimit
        @test c.stopping_criteria[2] isa Engines.LowerBoundStability
    end

    @testset "convergence-with-stopping-chain" begin
        c = Engines.Convergence(deepcopy(CONVERGENCE_CHAIN_DICT))
        @test c.stopping_criteria isa Vector{Engines.StoppingCriteria}
        @test length(c.stopping_criteria) == 1
        @test c.stopping_criteria[1] isa Engines.StoppingChain
        chain = c.stopping_criteria[1]
        @test length(chain.rules) == 2
        @test chain.rules[1] isa Engines.IterationLimit
        @test chain.rules[2] isa Engines.LowerBoundStability
    end

    @testset "convergence-multiple-criteria-invalid-inner" begin
        d = deepcopy(CONVERGENCE_MULTI_DICT)
        d["stopping_criteria"][1]["params"]["num_iterations"] = 0
        @test_throws r"IterationLimit - num_iterations \(0\) must be positive" Engines.Convergence(
            d
        )
    end

    @testset "convergence-empty-stopping-criteria-array" begin
        d = deepcopy(CONVERGENCE_DICT)
        d["stopping_criteria"] = Any[]
        @test_throws r"Convergence - stopping_criteria .* must be non-empty" Engines.Convergence(
            d
        )
    end

    @testset "convergence-stopping-criteria-scalar" begin
        d = deepcopy(CONVERGENCE_DICT)
        d["stopping_criteria"] = 42
        @test_throws r"Convergence - Key 'stopping_criteria' .* can't be converted" Engines.Convergence(
            d
        )
    end

    @testset "convergence-stopping-criteria-non-dict-item" begin
        d = deepcopy(CONVERGENCE_DICT)
        d["stopping_criteria"] = Any[1]
        @test_throws r"Convergence - Key 'stopping_criteria' .* can't be converted" Engines.Convergence(
            d
        )
    end
end
