# CLASS Node -----------------------------------------------------------------------

function Node(d::Dict{String,Any})
    label = "Node $(get(d, "id", "?"))"
    assert_keys(d, NODE_SCHEMA; label)
    assert_types!(d, NODE_SCHEMA; label)
    d["end_datetime"] > d["start_datetime"] || error(
        "$label - end_datetime ($(d["end_datetime"])) must be greater than start_datetime ($(d["start_datetime"]))",
    )
    return Node(d["id"], d["stage"], d["start_datetime"], d["end_datetime"])
end

# CLASS Edge -----------------------------------------------------------------------

function Edge(d::Dict{String,Any})
    label = "Edge $(get(d, "source", "?"))->$(get(d, "target", "?"))"
    assert_keys(d, EDGE_SCHEMA; label)
    assert_types!(d, EDGE_SCHEMA; label)
    return Edge(d["source"], d["target"], d["probability"], d["discount_rate"])
end

# CLASS Graph -----------------------------------------------------------------------

function Graph(d::Dict{String,Any})
    label = "Graph"
    if haskey(d, "file")
        assert_types!(d, GRAPH_FILE_SCHEMA; label)
        merge!(d, read_jsonc(d["file"]))
    end
    assert_keys(d, GRAPH_SCHEMA; label)
    assert_types!(d, GRAPH_SCHEMA; label)
    return Graph(Node[Node(n) for n in d["nodes"]], Edge[Edge(e) for e in d["edges"]])
end
