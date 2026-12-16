import SDDPlab: StochasticProcess, Utils
const LabCore = SDDPlab.Core
using JuMP
using SDDP: SDDP
using GLPK
using Random

# The 1dsin_ar example is used only as an input fixture here (no end-to-end run).
const AR_EXAMPLE_FILE =
    joinpath(@__DIR__, "..", "..", "example", "1dsin_ar", "data", "inflow_scenarios.jsonc")

__ar_example_dict() = Utils.read_jsonc(AR_EXAMPLE_FILE, CompositeException())

function __ar_season_dict(season::Int, coefficients::Vector{Float64})
    return Dict{String,Any}(
        "season" => season,
        "coefficients" => coefficients,
        "residual_variance" => 0.5,
        "scale_parameters" => [100.0 + season, 10.0 + season],
    )
end

function __gaussian_copula_dict(season::Int, n::Int)
    identity_rows = [[i == j ? 1.0 : 0.0 for j in 1:n] for i in 1:n]
    return Dict{String,Any}(
        "season" => season, "kind" => "GaussianCopula", "parameters" => identity_rows
    )
end

# Two periodic elements with different lags, to exercise the multi-element
# state indexing and lag memory constraints.
function __ar_two_elements_dict()
    seasons = 1:4
    return Dict{String,Any}(
        "marginal_models" => [
            Dict{String,Any}(
                "id" => 1,
                "initial_values" => [50.0, 40.0],
                "models" => [
                    __ar_season_dict(s, s == 2 ? [0.5, -0.2] : [0.6]) for s in seasons
                ],
            ),
            Dict{String,Any}(
                "id" => 2,
                "initial_values" => [30.0],
                "models" => [__ar_season_dict(s, [0.4]) for s in seasons],
            ),
        ],
        "copulas" => [__gaussian_copula_dict(s, 2) for s in seasons],
    )
end

# Single model => SimpleARparameters
function __ar_simple_dict()
    return Dict{String,Any}(
        "marginal_models" => [
            Dict{String,Any}(
                "id" => 1,
                "initial_values" => [10.0],
                "models" => [__ar_season_dict(1, [0.7])],
            ),
        ],
    )
end

function __build_ar_policy_graph(s, num_stages::Int)
    return SDDP.LinearPolicyGraph(;
        stages = num_stages,
        sense = :Min,
        lower_bound = 0.0,
        optimizer = GLPK.Optimizer,
    ) do m, node
        n = length(s)
        m[LabCore.INFLOW] = @variable(m, [1:n], base_name = String(LabCore.INFLOW))
        StochasticProcess.add_inflow_uncertainty!(m, s, node)
        SDDP.parameterize(m, [zeros(n)]) do ω
            JuMP.fix.(m[LabCore.ω_INFLOW], ω)
        end
        SDDP.@stageobjective(m, 0.0)
    end
end

@testset "stochasticprocess-autoregressive" begin
    @testset "example-periodic" begin
        e = CompositeException()
        s = StochasticProcess.AutoRegressive(__ar_example_dict(), e)
        @test s isa StochasticProcess.AutoRegressive
        @test length(e) == 0
        @test length(s) == 1
        @test StochasticProcess.__get_ids(s) == [1]
        n, period, lags = size(s)
        @test (n, period, lags) == (1, 12, [2])
        @test size(s, 2) == 12

        # season 2 has an order-2 model, others order 1 (padded with zeros)
        @test length(StochasticProcess.__get_ar_parameters(s, 2)[1]) == 2
        @test length(StochasticProcess.__get_ar_parameters(s, 1)[1]) == 1
        padded = StochasticProcess.__get_ar_parameters(s, 1, true)[1]
        @test length(padded) == 2 && padded[2] == 0.0
        @test length(StochasticProcess.__get_ar_scale(s, 3)[1]) == 2

        saa = StochasticProcess.__generate_saa(MersenneTwister(0), s, 11, 4, 3)
        @test length(saa) == 4
        @test all(length(stage) == 3 for stage in saa)
        @test all(length(b) == 1 for stage in saa for b in stage)

        g = __build_ar_policy_graph(s, 3)
        sp = g[1].subproblem
        @test length(sp[LabCore.STCHP]) == 2
        @test haskey(JuMP.object_dictionary(sp), :ar_memory)
    end

    @testset "two-elements" begin
        e = CompositeException()
        s = StochasticProcess.AutoRegressive(__ar_two_elements_dict(), e)
        @test s isa StochasticProcess.AutoRegressive
        @test size(s) == (2, 4, [2, 1])
        @test length(StochasticProcess.__get_lag_scales(s, 1)[1]) == 2

        g = __build_ar_policy_graph(s, 4)
        for node in 1:4
            sp = g[node].subproblem
            @test length(sp[LabCore.STCHP]) == 3
            @test length(sp[LabCore.ω_INFLOW]) == 2
        end
        SDDP.train(g; iteration_limit = 1, print_level = 0)
        sims = SDDP.simulate(g, 1, [LabCore.INFLOW])
        @test length(sims[1]) == 4
    end

    @testset "simple" begin
        e = CompositeException()
        d = __ar_simple_dict()
        # Built from the univariate model directly: a single-season AR cannot share
        # a noise model with the multi-season examples above.
        uar = StochasticProcess.UnivariateAutoRegressive(d["marginal_models"][1], e)
        @test uar.model isa StochasticProcess.SimpleARparameters
        @test length(uar.model) == 1
        @test StochasticProcess.__get_lag(uar) == 1
        @test StochasticProcess.__get_ar_parameters(uar, 5, true) == [0.7]
        @test StochasticProcess.__get_ar_scale(uar, 5) == [101.0, 11.0]
        @test length(e) == 0
    end

    @testset "invalid" begin
        @testset "missing-copulas" begin
            d = __ar_two_elements_dict()
            delete!(d, "copulas")
            e = CompositeException()
            @test StochasticProcess.AutoRegressive(d, e) === nothing
            @test length(e) > 0
        end
        @testset "univariate-missing-key" begin
            d = __ar_two_elements_dict()["marginal_models"][1]
            delete!(d, "initial_values")
            e = CompositeException()
            @test StochasticProcess.UnivariateAutoRegressive(d, e) === nothing
            @test length(e) > 0
        end
        @testset "univariate-non-positive-id" begin
            d = __ar_two_elements_dict()["marginal_models"][1]
            d["id"] = 0
            e = CompositeException()
            @test StochasticProcess.UnivariateAutoRegressive(d, e) === nothing
            @test length(e) > 0
        end
        @testset "parameters-wrong-type" begin
            d = __ar_season_dict(1, [0.5])
            d["coefficients"] = "not a vector"
            e = CompositeException()
            @test StochasticProcess.SimpleARparameters(d, e) === nothing
            @test length(e) > 0
        end
        @testset "parameters-non-positive-season" begin
            d = __ar_season_dict(0, [0.5])
            e = CompositeException()
            @test StochasticProcess.SimpleARparameters(d, e) === nothing
            @test length(e) > 0
        end
        @testset "parameters-non-positive-variance" begin
            d = __ar_season_dict(1, [0.5])
            d["residual_variance"] = -1.0
            e = CompositeException()
            @test StochasticProcess.SimpleARparameters(d, e) === nothing
            @test length(e) > 0
        end
        @testset "periodic-skips-invalid-seasons" begin
            models = [__ar_season_dict(1, [0.5]), __ar_season_dict(0, [0.5])]
            e = CompositeException()
            p = StochasticProcess.PeriodicARparameters(models, e)
            @test length(p) == 1
            @test length(e) > 0
        end
    end
end
