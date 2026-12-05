import SDDPlab: Scenarios

function __graph_node(id, stage, start_datetime, end_datetime)
    return Dict{String,Any}(
        "id" => id,
        "stage" => stage,
        "start_datetime" => start_datetime,
        "end_datetime" => end_datetime,
    )
end

function __graph_edge(source, target, probability)
    return Dict{String,Any}(
        "source" => source,
        "target" => target,
        "probability" => probability,
        "discount_rate" => 0.0,
    )
end

GRAPH_DICT = Dict{String,Any}(
    "nodes" => [
        __graph_node(1, 1, "2024-01-01", "2024-02-01"),
        __graph_node(2, 2, "2024-02-01", "2024-03-01"),
    ],
    "edges" => [__graph_edge(1, 2, 1.0)],
)

@testset "scenarios-graph" begin

    # --- Valid construction ---

    @testset "graph-valid" begin
        g = Scenarios.Graph(deepcopy(GRAPH_DICT))
        @test g isa Scenarios.Graph
        @test length(g.nodes) == 2
        @test length(g.edges) == 1
        @test g.edges[1].source == 1
        @test g.edges[1].target == 2
        @test isnothing(Scenarios.check_consistency(g))
    end

    @testset "graph-root-node-id" begin
        g = Scenarios.Graph(deepcopy(GRAPH_DICT))
        @test Scenarios.get_root_node_id(g) == 1
    end

    @testset "graph-valid-from-file" begin
        g = cd(example_data_dir) do
            Scenarios.Graph(Dict{String,Any}("file" => "graph.jsonc"))
        end
        @test g isa Scenarios.Graph
        @test length(g.nodes) == 4
        @test length(g.edges) == 3
        @test isnothing(Scenarios.check_consistency(g))
    end

    @testset "graph-file-not-found" begin
        d = Dict{String,Any}("file" => "nonexistent-graph.jsonc")
        @test_throws r"nonexistent-graph.jsonc not found!" Scenarios.Graph(d)
    end

    # --- Graph keys and types ---

    @testset "graph-missing-nodes-key" begin
        d = deepcopy(GRAPH_DICT)
        delete!(d, "nodes")
        @test_throws r"Graph - key 'nodes' not found" Scenarios.Graph(d)
    end

    @testset "graph-missing-edges-key" begin
        d = deepcopy(GRAPH_DICT)
        delete!(d, "edges")
        @test_throws r"Graph - key 'edges' not found" Scenarios.Graph(d)
    end

    @testset "graph-empty-nodes" begin
        d = deepcopy(GRAPH_DICT)
        d["nodes"] = Dict{String,Any}[]
        @test_throws r"Graph - nodes .* must be non-empty" Scenarios.Graph(d)
    end

    @testset "graph-nodes-wrong-type" begin
        d = deepcopy(GRAPH_DICT)
        d["nodes"] = 1
        @test_throws r"Graph - Key 'nodes' \(1\) can't be converted" Scenarios.Graph(d)
    end

    # --- Node validation ---

    @testset "node-missing-id" begin
        d = deepcopy(GRAPH_DICT)
        delete!(d["nodes"][1], "id")
        @test_throws r"Node \? - key 'id' not found" Scenarios.Graph(d)
    end

    @testset "node-missing-stage" begin
        d = deepcopy(GRAPH_DICT)
        delete!(d["nodes"][1], "stage")
        @test_throws r"Node 1 - key 'stage' not found" Scenarios.Graph(d)
    end

    @testset "node-negative-id" begin
        d = deepcopy(GRAPH_DICT)
        d["nodes"][1]["id"] = -1
        @test_throws r"Node -1 - id \(-1\) must be positive" Scenarios.Graph(d)
    end

    @testset "node-zero-id" begin
        d = deepcopy(GRAPH_DICT)
        d["nodes"][1]["id"] = 0
        @test_throws r"Node 0 - id \(0\) must be positive" Scenarios.Graph(d)
    end

    @testset "node-zero-stage" begin
        d = deepcopy(GRAPH_DICT)
        d["nodes"][1]["stage"] = 0
        @test_throws r"Node 1 - stage \(0\) must be positive" Scenarios.Graph(d)
    end

    @testset "node-negative-stage" begin
        d = deepcopy(GRAPH_DICT)
        d["nodes"][1]["stage"] = -1
        @test_throws r"Node 1 - stage \(-1\) must be positive" Scenarios.Graph(d)
    end

    @testset "node-end-datetime-before-start" begin
        d = deepcopy(GRAPH_DICT)
        d["nodes"][1]["start_datetime"] = "2024-03-01"
        d["nodes"][1]["end_datetime"] = "2024-01-01"
        @test_throws r"Node 1 - end_datetime .* must be greater than start_datetime" Scenarios.Graph(
            d
        )
    end

    @testset "node-end-datetime-equal-start" begin
        d = deepcopy(GRAPH_DICT)
        d["nodes"][1]["start_datetime"] = "2024-01-01"
        d["nodes"][1]["end_datetime"] = "2024-01-01"
        @test_throws r"Node 1 - end_datetime .* must be greater than start_datetime" Scenarios.Graph(
            d
        )
    end

    # --- Edge validation ---

    @testset "edge-missing-source" begin
        d = deepcopy(GRAPH_DICT)
        delete!(d["edges"][1], "source")
        @test_throws r"Edge \?->2 - key 'source' not found" Scenarios.Graph(d)
    end

    @testset "edge-negative-probability" begin
        d = deepcopy(GRAPH_DICT)
        d["edges"][1]["probability"] = -0.5
        @test_throws r"Edge 1->2 - probability \(-0.5\) must be in" Scenarios.Graph(d)
    end

    @testset "edge-probability-greater-than-one" begin
        d = deepcopy(GRAPH_DICT)
        d["edges"][1]["probability"] = 1.5
        @test_throws r"Edge 1->2 - probability \(1.5\) must be in" Scenarios.Graph(d)
    end

    @testset "edge-probability-zero-builds" begin
        d = deepcopy(GRAPH_DICT)
        d["edges"][1]["probability"] = 0.0
        @test Scenarios.Graph(d) isa Scenarios.Graph
    end

    @testset "edge-negative-discount-rate" begin
        d = deepcopy(GRAPH_DICT)
        d["edges"][1]["discount_rate"] = -0.1
        @test_throws r"Edge 1->2 - discount_rate \(-0.1\) must be non-negative" Scenarios.Graph(
            d
        )
    end

    # --- Graph consistency ---

    @testset "edge-nonexistent-source" begin
        d = deepcopy(GRAPH_DICT)
        d["edges"][1]["source"] = 99
        @test_throws r"Edge - source node id \(99\) not found in nodes" Scenarios.check_consistency(
            Scenarios.Graph(d)
        )
    end

    @testset "edge-nonexistent-target" begin
        d = deepcopy(GRAPH_DICT)
        d["edges"][1]["target"] = 99
        @test_throws r"Edge - target node id \(99\) not found in nodes" Scenarios.check_consistency(
            Scenarios.Graph(d)
        )
    end

    @testset "graph-duplicate-node-ids" begin
        d = deepcopy(GRAPH_DICT)
        d["nodes"][2]["id"] = 1
        d["edges"][1]["target"] = 1
        @test_throws r"Graph - node ids must be unique" Scenarios.check_consistency(
            Scenarios.Graph(d)
        )
    end

    @testset "graph-multiple-root-nodes" begin
        d = Dict{String,Any}(
            "nodes" => [
                __graph_node(1, 1, "2024-01-01", "2024-02-01"),
                __graph_node(2, 1, "2024-01-01", "2024-02-01"),
                __graph_node(3, 2, "2024-02-01", "2024-03-01"),
            ],
            "edges" => [__graph_edge(1, 3, 1.0), __graph_edge(2, 3, 1.0)],
        )
        @test_throws r"Graph must have exactly one root node" Scenarios.check_consistency(
            Scenarios.Graph(d)
        )
    end

    @testset "graph-unreachable-nodes" begin
        d = Dict{String,Any}(
            "nodes" => [
                __graph_node(1, 1, "2024-01-01", "2024-02-01"),
                __graph_node(2, 2, "2024-02-01", "2024-03-01"),
                __graph_node(3, 3, "2024-03-01", "2024-04-01"),
                __graph_node(4, 4, "2024-04-01", "2024-05-01"),
            ],
            "edges" =>
                [__graph_edge(1, 2, 1.0), __graph_edge(3, 4, 1.0), __graph_edge(4, 3, 1.0)],
        )
        @test_throws r"Graph - nodes .* are not reachable from root node 1" Scenarios.check_consistency(
            Scenarios.Graph(d)
        )
    end

    # --- Same-stage datetime consistency ---

    @testset "same-stage-consistent-datetimes" begin
        d = Dict{String,Any}(
            "nodes" => [
                __graph_node(1, 1, "2024-01-01", "2024-02-01"),
                __graph_node(2, 2, "2024-02-01", "2024-03-01"),
                __graph_node(3, 2, "2024-02-01", "2024-03-01"),
            ],
            "edges" => [__graph_edge(1, 2, 0.5), __graph_edge(1, 3, 0.5)],
        )
        @test isnothing(Scenarios.check_consistency(Scenarios.Graph(d)))
    end

    @testset "same-stage-inconsistent-start-datetime" begin
        d = Dict{String,Any}(
            "nodes" => [
                __graph_node(1, 1, "2024-01-01", "2024-02-01"),
                __graph_node(2, 2, "2024-02-01", "2024-03-01"),
                __graph_node(3, 2, "2024-04-01", "2024-05-01"),
            ],
            "edges" => [__graph_edge(1, 2, 0.5), __graph_edge(1, 3, 0.5)],
        )
        @test_throws r"Graph - nodes at stage 2 have inconsistent datetimes" Scenarios.check_consistency(
            Scenarios.Graph(d)
        )
    end

    @testset "same-stage-inconsistent-end-datetime" begin
        d = Dict{String,Any}(
            "nodes" => [
                __graph_node(1, 1, "2024-01-01", "2024-02-01"),
                __graph_node(2, 2, "2024-02-01", "2024-03-01"),
                __graph_node(3, 2, "2024-02-01", "2024-04-01"),
            ],
            "edges" => [__graph_edge(1, 2, 0.5), __graph_edge(1, 3, 0.5)],
        )
        @test_throws r"Graph - nodes at stage 2 have inconsistent datetimes" Scenarios.check_consistency(
            Scenarios.Graph(d)
        )
    end

    @testset "multiple-stages-one-inconsistent" begin
        d = Dict{String,Any}(
            "nodes" => [
                __graph_node(1, 1, "2024-01-01", "2024-02-01"),
                __graph_node(2, 1, "2024-01-01", "2024-02-01"),
                __graph_node(3, 2, "2024-02-01", "2024-03-01"),
                __graph_node(4, 2, "2024-05-01", "2024-06-01"),
            ],
            "edges" => [
                __graph_edge(1, 3, 0.5),
                __graph_edge(1, 4, 0.5),
                __graph_edge(2, 3, 0.5),
                __graph_edge(2, 4, 0.5),
            ],
        )
        @test_throws r"Graph - nodes at stage 2 have inconsistent datetimes" Scenarios.check_consistency(
            Scenarios.Graph(d)
        )
    end

    @testset "multiple-stages-both-inconsistent-reports-first-stage" begin
        d = Dict{String,Any}(
            "nodes" => [
                __graph_node(1, 1, "2024-01-01", "2024-02-01"),
                __graph_node(2, 1, "2024-03-01", "2024-04-01"),
                __graph_node(3, 2, "2024-02-01", "2024-03-01"),
                __graph_node(4, 2, "2024-05-01", "2024-06-01"),
            ],
            "edges" => [
                __graph_edge(1, 3, 0.5),
                __graph_edge(1, 4, 0.5),
                __graph_edge(2, 3, 0.5),
                __graph_edge(2, 4, 0.5),
            ],
        )
        @test_throws r"Graph - nodes at stage 1 have inconsistent datetimes" Scenarios.check_consistency(
            Scenarios.Graph(d)
        )
    end

    # --- Probabilities ---

    @testset "graph-probabilities-not-summing-to-one" begin
        d = Dict{String,Any}(
            "nodes" => [
                __graph_node(1, 1, "2024-01-01", "2024-02-01"),
                __graph_node(2, 2, "2024-02-01", "2024-03-01"),
                __graph_node(3, 2, "2024-02-01", "2024-03-01"),
            ],
            "edges" => [__graph_edge(1, 2, 0.3), __graph_edge(1, 3, 0.3)],
        )
        @test_throws r"Graph - outgoing probabilities from node 1 sum to" Scenarios.check_consistency(
            Scenarios.Graph(d)
        )
    end
end
