# SCHEMA --------------------------------------------------------------------------------------

const NODE_SCHEMA = [
    FieldRule("id", Integer; constraints = [positive()]),
    FieldRule("stage", Integer; constraints = [positive()]),
    FieldRule("start_datetime", DateTime),
    FieldRule("end_datetime", DateTime),
]

const EDGE_SCHEMA = [
    FieldRule("source", Integer),
    FieldRule("target", Integer),
    FieldRule("probability", Real; constraints = [in_range(0.0, 1.0)]),
    FieldRule("discount_rate", Real; constraints = [non_negative()]),
]

const GRAPH_FILE_SCHEMA = [FieldRule("file", String)]

const GRAPH_SCHEMA = [
    FieldRule("nodes", Vector{Dict{String,Any}}; constraints = [non_empty()]),
    FieldRule("edges", Vector{Dict{String,Any}}),
]

# CONSISTENCY ---------------------------------------------------------------------------------

function check_consistency(g::Graph)
    node_ids = [n.id for n in g.nodes]
    assert_unique(node_ids, "Graph - node ids")

    for edge in g.edges
        edge.source in node_ids ||
            error("Edge - source node id ($(edge.source)) not found in nodes")
        edge.target in node_ids ||
            error("Edge - target node id ($(edge.target)) not found in nodes")
    end

    stage_datetimes = Dict{Integer,Tuple{DateTime,DateTime}}()
    for node in g.nodes
        actual = (node.start_datetime, node.end_datetime)
        expected = get!(stage_datetimes, node.stage, actual)
        expected == actual || error(
            "Graph - nodes at stage $(node.stage) have inconsistent datetimes: " *
            "found $(expected[1]) to $(expected[2]) and $(actual[1]) to $(actual[2])",
        )
    end

    root_ids = setdiff(node_ids, [edge.target for edge in g.edges])
    length(root_ids) == 1 ||
        error("Graph must have exactly one root node, found $(length(root_ids)): $root_ids")
    root_id = only(root_ids)

    for node in g.nodes
        outgoing = [edge.probability for edge in g.edges if edge.source == node.id]
        isempty(outgoing) && continue
        prob_sum = sum(outgoing)
        abs(prob_sum - 1.0) <= 1e-6 || error(
            "Graph - outgoing probabilities from node $(node.id) sum to $prob_sum, expected 1.0",
        )
    end

    reachable = Set{Integer}([root_id])
    frontier = [root_id]
    while !isempty(frontier)
        current = popfirst!(frontier)
        for edge in g.edges
            if edge.source == current && !(edge.target in reachable)
                push!(reachable, edge.target)
                push!(frontier, edge.target)
            end
        end
    end
    unreachable = setdiff(Set(node_ids), reachable)
    isempty(unreachable) ||
        error("Graph - nodes $unreachable are not reachable from root node $root_id")
    return nothing
end
