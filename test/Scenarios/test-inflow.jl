import SDDPlab: Scenarios, StochasticProcess, Utils
using JSON

# Copulas 1.0.1 rejects d=1 copulas, so the 1-hydro example cannot build here (pre-existing):
# the file-backed fixture is the example derived as 2 hydros (duplicated marginal, identity copulas).
function __inflow_example_params()
    params = cd(example_data_dir) do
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

NAIVE_INFLOW_DICT = Dict{String,Any}(
    "marginal_models" => [
        Dict{String,Any}(
            "id" => id,
            "distributions" => [
                Dict{String,Any}(
                    "season" => 1, "kind" => "Normal", "parameters" => [70.0, 7.0]
                ),
            ],
        ) for id in 1:2
    ],
    "copulas" => [
        Dict{String,Any}(
            "season" => 1,
            "kind" => "GaussianCopula",
            "parameters" => [[1.0, 0.0], [0.0, 1.0]],
        ),
    ],
)

INFLOW_DICT = Dict{String,Any}(
    "stochastic_process" =>
        Dict{String,Any}("kind" => "Naive", "params" => NAIVE_INFLOW_DICT),
)

@testset "scenarios-inflow" begin
    @testset "inflow-valid" begin
        d = deepcopy(INFLOW_DICT)
        inflow = Scenarios.InflowScenarios(d)
        @test inflow isa Scenarios.InflowScenarios
        process = Scenarios.get_stochastic_process(inflow)
        @test process isa StochasticProcess.Naive
        @test size(process) == (2, 1)  # 2 hydros (fixture above), 1 season
    end

    @testset "inflow-valid-from-file" begin
        mktempdir() do dir
            write(
                joinpath(dir, "inflow_scenarios.jsonc"),
                JSON.json(__inflow_example_params()),
            )
            d = Dict{String,Any}(
                "stochastic_process" => Dict{String,Any}(
                    "kind" => "Naive",
                    "params" => Dict{String,Any}("file" => "inflow_scenarios.jsonc"),
                ),
            )
            inflow = cd(dir) do
                Scenarios.InflowScenarios(d)
            end
            @test inflow isa Scenarios.InflowScenarios
            @test inflow.stochastic_process isa StochasticProcess.Naive
            @test length(inflow.stochastic_process) == 2
        end
    end

    @testset "inflow-file-not-found" begin
        d = deepcopy(INFLOW_DICT)
        d["stochastic_process"]["params"] = Dict{String,Any}(
            "file" => "missing-inflow.jsonc"
        )
        @test_throws r"missing-inflow.jsonc not found!" Scenarios.InflowScenarios(d)
    end

    @testset "inflow-invalid-key" begin
        d = deepcopy(INFLOW_DICT)
        pop!(d, "stochastic_process")
        @test_throws "inflow - key 'stochastic_process' not found" Scenarios.InflowScenarios(
            d
        )
    end

    @testset "inflow-invalid-type" begin
        d = deepcopy(INFLOW_DICT)
        d["stochastic_process"] = nothing
        @test_throws "inflow - Key 'stochastic_process' (nothing) can't be converted" Scenarios.InflowScenarios(
            d
        )
    end

    @testset "inflow-unknown-kind" begin
        d = deepcopy(INFLOW_DICT)
        d["stochastic_process"]["kind"] = "Bogus"
        @test_throws r"stochastic_process - Kind \(Bogus\) not recognized" Scenarios.InflowScenarios(
            d
        )
    end

    @testset "inflow-wrong-slot" begin
        d = deepcopy(INFLOW_DICT)
        d["stochastic_process"]["kind"] = "UnitaryNaive"
        @test_throws r"stochastic_process - Kind \(UnitaryNaive\) is not a" Scenarios.InflowScenarios(
            d
        )
    end
end
