import SDDPlab: Algorithm

using Dates

REGULAR_DICT = convert(Dict{String,Any}, Dict("discount_rate" => 0.05))

CYCLIC_DICT = convert(
    Dict{String,Any},
    Dict(
        "discount_rate" => 0.05, "cycle_length" => 3, "cycle_stage" => 2, "max_depth" => 5
    ),
)

@testset "algorithm-scenario-graph" begin
    @testset "regular-scenario-graph-valid" begin
        d, e = __renew(REGULAR_DICT)
        g = Algorithm.RegularScenarioGraph(d, e)
        @test typeof(g) === Algorithm.RegularScenarioGraph
        @test length(e) == 0
        graph = Algorithm.generate_scenario_graph(g, 3)
        # linear graph: root 0 -> 1 -> 2 -> 3, no edge going back
        @test sort(collect(keys(graph.nodes))) == [0, 1, 2, 3]
        @test isempty(graph.nodes[3])
    end

    @testset "regular-scenario-graph-invalid-discount-rate" begin
        d, e = __renew(REGULAR_DICT)
        d = __modif_key(d, "discount_rate", -0.05)
        @test Algorithm.RegularScenarioGraph(d, e) === nothing
        @test __has_error(e, "discount rate (-0.05) must be positive")
    end

    @testset "cyclic-scenario-graph-valid" begin
        d, e = __renew(CYCLIC_DICT)
        @test typeof(Algorithm.CyclicScenarioGraph(d, e)) === Algorithm.CyclicScenarioGraph
        @test length(e) == 0
    end

    @testset "cyclic-scenario-graph-invalid-discount-rate" begin
        d, e = __renew(CYCLIC_DICT)
        d = __modif_key(d, "discount_rate", 1.00)
        @test Algorithm.CyclicScenarioGraph(d, e) === nothing
        @test __has_error(e, "discount rate (1.0) must be < 1")
    end

    @testset "cyclic-scenario-graph-invalid-cycle-length" begin
        d, e = __renew(CYCLIC_DICT)
        d = __modif_key(d, "cycle_length", 0)
        @test Algorithm.CyclicScenarioGraph(d, e) === nothing
        @test __has_error(e, "cycle_length (0) must be positive")
    end

    @testset "cyclic-scenario-graph-invalid-cycle-stage" begin
        d, e = __renew(CYCLIC_DICT)
        d = __modif_key(d, "cycle_stage", 0)
        @test Algorithm.CyclicScenarioGraph(d, e) === nothing
        @test __has_error(e, "cycle_stage (0) must be positive")
    end

    @testset "cyclic-scenario-graph-invalid-max-depth" begin
        d, e = __renew(CYCLIC_DICT)
        d = __modif_key(d, "max_depth", 3)
        @test Algorithm.CyclicScenarioGraph(d, e) === nothing
        @test __has_error(e, "max_depth (3) must contain at least one cycle")
    end

    @testset "cyclic-scenario-graph-generation" begin
        d, e = __renew(CYCLIC_DICT)
        g = Algorithm.CyclicScenarioGraph(d, e)
        @test Algorithm.get_scenario_graph_max_depth(g) == 5
        graph = Algorithm.generate_scenario_graph(g, 4)
        # root 0 -> 1 -> 2 -> 3 -> 4 -> back to stage 2
        @test sort(collect(keys(graph.nodes))) == [0, 1, 2, 3, 4]
        @test any(child == 2 for (child, _) in graph.nodes[4])
    end
end
