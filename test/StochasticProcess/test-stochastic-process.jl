import SDDPlab: Utils, StochasticProcess

const SP_LABEL = "stochastic_process"

# Copulas 1.0.1 rejects d=1 copulas ("a public copula requires dimension d >= 2"), so the
# 1-hydro examples cannot build in this environment (pre-existing at baseline 77809b7).
# The fixture is derived as a 2-hydro model: duplicate the marginal model, identity copulas.
function __sp_params(data_dir::String)
    params = cd(data_dir) do
        Utils.read_jsonc("inflow_scenarios.jsonc")
    end
    second = deepcopy(params["marginal_models"][1])
    second["id"] = 2
    push!(params["marginal_models"], second)
    for copula in params["copulas"]
        copula["parameters"] = [[1.0, 0.0], [0.0, 1.0]]
    end
    return params
end

function __sp_dict(kind::String, params::Dict{String,Any})
    return Dict{String,Any}("kind" => kind, "params" => params)
end

function __sp_build(sp_d::Dict{String,Any})
    return Utils.__single_object_factory(
        StochasticProcess,
        sp_d,
        StochasticProcess.AbstractStochasticProcess;
        label = SP_LABEL,
    )
end

NAIVE_PARAMS = __sp_params(example_data_dir)
# 1dtoy with a periodic AR inflow over 12 seasons, order 2 in season 2 and 1 in the
# others (see test/variants.jl)
AR_PARAMS = __sp_params(
    joinpath(
        __ar_toy(; seasons = 12, coefficients = s -> s == 2 ? [0.6, 0.2] : [0.6]), "data"
    ),
)

@testset "stochastic-process" begin
    @testset "naive-valid" begin
        sp = __sp_build(__sp_dict("Naive", deepcopy(NAIVE_PARAMS)))
        @test sp isa StochasticProcess.Naive
        @test length(sp) == 2
        @test size(sp) == (2, 4)
    end

    @testset "autoregressive-valid" begin
        sp = __sp_build(__sp_dict("AutoRegressive", deepcopy(AR_PARAMS)))
        @test sp isa StochasticProcess.AutoRegressive
        @test length(sp) == 2
        @test sp.noise_model isa StochasticProcess.Naive
        @test length(StochasticProcess.get_ar_parameters(sp, 2)[1]) == 2
    end

    @testset "autoregressive-invalid-season" begin
        params = deepcopy(AR_PARAMS)
        params["marginal_models"][1]["models"][1]["season"] = 0
        @test_throws r"AutoRegressive 1 models\[1\] - season \(0\) must be positive" __sp_build(
            __sp_dict("AutoRegressive", params)
        )
    end

    @testset "autoregressive-invalid-periodic-model-is-not-dropped" begin
        params = deepcopy(AR_PARAMS)
        params["marginal_models"][1]["models"][5]["residual_variance"] = 0.0
        @test_throws r"AutoRegressive 1 models\[5\] - residual_variance \(0\.0\) must be positive" __sp_build(
            __sp_dict("AutoRegressive", params)
        )
    end

    @testset "autoregressive-invalid-id" begin
        params = deepcopy(AR_PARAMS)
        params["marginal_models"][1]["id"] = 0
        @test_throws r"AutoRegressive 0 - id \(0\) must be positive" __sp_build(
            __sp_dict("AutoRegressive", params)
        )
    end

    @testset "autoregressive-missing-copulas" begin
        params = deepcopy(AR_PARAMS)
        delete!(params, "copulas")
        @test_throws r"AutoRegressive - key 'copulas' not found" __sp_build(
            __sp_dict("AutoRegressive", params)
        )
    end

    @testset "autoregressive-input-not-mutated" begin
        params = deepcopy(AR_PARAMS)
        snapshot = deepcopy(params)
        StochasticProcess.AutoRegressive(params)
        @test params == snapshot
    end
end
