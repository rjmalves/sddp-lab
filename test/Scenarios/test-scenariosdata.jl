import SDDPlab: Scenarios
import SDDPlab: Utils

using Dates
using DataFrames
using JSON

NAIVE_INFLOW_DICT = Dict{String,Any}(
    "marginal_models" => [
        Dict{String,Any}(
            "id" => 1,
            "distributions" => [
                Dict{String,Any}(
                    "season" => 1, "kind" => "Normal", "parameters" => [70.0, 7.0]
                ),
            ],
        ),
    ],
    "copulas" => [
        Dict{String,Any}(
            "season" => 1, "kind" => "GaussianCopula", "parameters" => [[1.0]]
        ),
    ],
)

INFLOW_DICT = Dict{String,Any}(
    "stochastic_process" =>
        Dict{String,Any}("kind" => "Naive", "params" => NAIVE_INFLOW_DICT),
)

LOAD_DICT = Dict{String,Any}(
    "kind" => "DeterministicLoad",
    "params" => Dict{String,Any}(
        "values" =>
            [Dict{String,Any}("bus_id" => 1, "stage_index" => 1, "value" => 100.0)],
    ),
)

DICT = Dict{String,Any}(
    "seed" => 42,
    "initial_season" => 1,
    "branchings" => 1,
    "inflow" => INFLOW_DICT,
    "load" => LOAD_DICT,
)

@testset "scenarios-scenariosdata" begin
    @testset "scenariosdata-valid" begin
        d, e = __renew(DICT)
        u = Scenarios.ScenariosData(d, e)
        @test typeof(u) === Scenarios.ScenariosData
        @test length(e) == 0
        @test Scenarios.get_load(1, 1, u) == 100.0
    end
    @testset "scenariosdata-invalid-branchings" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "branchings", 0)
        @test Scenarios.ScenariosData(d, e) === nothing
        @test __has_error(e, "branchings (0) must be positive")
    end
    @testset "scenariosdata-valid-from-file" begin
        e = CompositeException()
        u = __with_case_dir(example_data_dir) do
            Scenarios.ScenariosData("scenarios.jsonc", e)
        end
        @test typeof(u) === Scenarios.ScenariosData
        @test length(e) == 0
        # 1dtoy: seed 42, 10 branchings, flat load of 75.0 at bus 1
        @test (u.seed, u.branchings) == (42, 10)
        @test all(Scenarios.get_load(1, t, u) == 75.0 for t in 1:4)
        # one hydro, 4 stages x 10 branchings of strictly positive inflows
        saa = Scenarios.generate_saa(u, 4)
        @test length(saa) == 4
        @test all(length(stage) == 10 for stage in saa)
        # LogNormal marginals: every sampled inflow is positive
        @test all(all(v .> 0) for stage in saa for v in stage)
    end
end