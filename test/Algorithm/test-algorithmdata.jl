import SDDPlab: Algorithm
import SDDPlab: Utils

using Dates
using DataFrames
using JSON

DICT = Dict{String,Any}(
    "scenario_graph" =>
        Dict("kind" => "RegularScenarioGraph", "params" => Dict("discount_rate" => 1.00)),
    "horizon" => Dict(
        "kind" => "ExplicitHorizon",
        "params" => Dict(
            "file" => "stages.csv",
            "stages" => [
                Dict(
                    "index" => 1,
                    "start_date" => DateTime(2020, 1, 1),
                    "end_date" => DateTime(2020, 2, 1),
                ),
            ],
        ),
    ),
)

@testset "algorithm-algorithmdata" begin
    @testset "algorithm-valid" begin
        d, e = __renew(DICT)
        a = Algorithm.AlgorithmData(d, e)
        @test typeof(a) === Algorithm.AlgorithmData
        @test length(e) == 0
        @test Algorithm.get_number_of_stages(a) == 1
        @test Algorithm.get_scenario_graph(a) isa Algorithm.RegularScenarioGraph
    end
    @testset "algorithm-valid-from-file" begin
        e = CompositeException()
        a = __with_case_dir(example_data_dir) do
            Algorithm.AlgorithmData("algorithm.jsonc", e)
        end
        @test typeof(a) === Algorithm.AlgorithmData
        @test length(e) == 0
        # 1dtoy: 4 monthly stages from stages.csv on a regular (linear) graph
        @test Algorithm.get_number_of_stages(a) == 4
        @test Algorithm.get_scenario_graph(a) isa Algorithm.RegularScenarioGraph
        graph = Algorithm.generate_scenario_graph(a)
        @test sort(collect(keys(graph.nodes))) == [0, 1, 2, 3, 4]
    end
end