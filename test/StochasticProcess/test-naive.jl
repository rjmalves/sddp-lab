import SDDPlab: StochasticProcess, Utils
using JuMP
using Random

const NAIVE_EXAMPLE_FILE = joinpath(example_data_dir, "inflow_scenarios.jsonc")

@testset "stochasticprocess-naive" begin
    @testset "example" begin
        e = CompositeException()
        d = Utils.read_jsonc(NAIVE_EXAMPLE_FILE, e)
        s = StochasticProcess.Naive(d, e)
        @test s isa StochasticProcess.Naive
        @test length(e) == 0
        @test length(s) == 1
        @test size(s) == (1, 4)
        @test size(s, 2) == 4
        @test StochasticProcess.__get_ids(s) == [1]

        Random.seed!(0)
        saa = StochasticProcess.generate_saa(s, 1, 6, 3)
        @test length(saa) == 6
        @test all(length(stage) == 3 for stage in saa)
        # LogNormal marginals => strictly positive inflows
        @test all(b[1] > 0 for stage in saa for b in stage)
        # Same seed, same SAA
        a1 = StochasticProcess.__generate_saa(MersenneTwister(1), s, 2, 3, 2)
        a2 = StochasticProcess.__generate_saa(MersenneTwister(1), s, 2, 3, 2)
        @test a1 == a2

        m = JuMP.Model()
        m[SDDPlab.Core.INFLOW] = @variable(m, [1:1])
        StochasticProcess.add_inflow_uncertainty!(m, s, 1)
        @test length(m[SDDPlab.Core.ω_INFLOW]) == 1
        @test haskey(JuMP.object_dictionary(m), :inflow_model)
    end

    @testset "validators" begin
        @test StochasticProcess.__validate_naive_keys_types(
            Dict{String,Any}(), CompositeException()
        )
        @test StochasticProcess.__validate_distribution_name("LogNormal") === true
        @test StochasticProcess.__validate_distribution_name("NotADistribution") isa
            AssertionError
        @test StochasticProcess.__validate_distribution_params("LogNormal", [3.6, 0.48]) ===
            true
        @test StochasticProcess.__validate_distribution_params("LogNormal", [1.0, -1.0]) isa
            AssertionError
        @test StochasticProcess.__validate_copula_name("GaussianCopula") === true
        @test StochasticProcess.__validate_copula_name("NotACopula") isa AssertionError
        @test StochasticProcess.__validate_copula_params(
            "GaussianCopula", [1.0 0.0; 0.0 1.0]
        ) === true
        @test StochasticProcess.__validate_copula_params("GaussianCopula", [1.0, 2.0]) isa
            AssertionError
    end
end
