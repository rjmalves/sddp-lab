# CLASS Line -----------------------------------------------------------------------

function Line(d::Dict{String,Any})
    label = "Line $(get(d, "id", "?"))"
    assert_keys(d, LINE_SCHEMA; label)
    assert_types!(d, LINE_SCHEMA; label)
    return Line(
        d["id"],
        d["name"],
        d["source_bus_id"],
        d["target_bus_id"],
        d["capacity"],
        d["exchange_penalty"],
    )
end

# CLASS Lines -----------------------------------------------------------------------

function Lines(d::Dict{String,Any})
    label = "lines"
    __load_entities_file!(d; label)
    assert_keys(d, LINES_SCHEMA; label)
    assert_types!(d, LINES_SCHEMA; label)
    return Lines(Line[Line(entity) for entity in d["entities"]])
end

# GENERAL METHODS --------------------------------------------------------------------------

function get_id(s::Line)::Integer
    return s.id
end

function get_params(s::Line)::Dict{String,Any}
    return Dict{String,Any}(
        "id" => s.id,
        "name" => s.name,
        "source_bus_id" => s.source_bus_id,
        "target_bus_id" => s.target_bus_id,
        "capacity" => s.capacity,
        "exchange_penalty" => s.exchange_penalty,
    )
end

function get_ids(ses::Lines)::Vector{Integer}
    return [get_id(b) for b in ses.entities]
end

function length(ses::Lines)::Integer
    return length(get_ids(ses))
end
