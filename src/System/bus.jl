# CLASS Bus -----------------------------------------------------------------------

function Bus(d::Dict{String,Any})
    label = "Bus $(get(d, "id", "?"))"
    assert_keys(d, BUS_SCHEMA; label)
    assert_types!(d, BUS_SCHEMA; label)
    return Bus(d["id"], d["name"], d["deficit_cost"])
end

# CLASS Buses -----------------------------------------------------------------------

function Buses(d::Dict{String,Any})
    label = "buses"
    __load_entities_file!(d; label)
    assert_keys(d, BUSES_SCHEMA; label)
    assert_types!(d, BUSES_SCHEMA; label)
    return Buses(Bus[Bus(entity) for entity in d["entities"]])
end

# GENERAL METHODS --------------------------------------------------------------------------

function get_id(s::Bus)::Integer
    return s.id
end

function get_params(s::Bus)::Dict{String,Any}
    return Dict{String,Any}(
        "id" => s.id, "name" => s.name, "deficit_cost" => s.deficit_cost
    )
end

function get_ids(ses::Buses)::Vector{Integer}
    return [get_id(b) for b in ses.entities]
end

function length(ses::Buses)::Integer
    return length(get_ids(ses))
end
