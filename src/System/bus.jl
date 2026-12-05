# CLASS Bus -----------------------------------------------------------------------

function Bus(d::Dict{String,Any})
    label = "Bus $(get(d, "id", "?"))"
    assert_keys(d, BUS_SCHEMA; label)
    assert_types!(d, BUS_SCHEMA; label)
    return Bus(d["id"], d["name"], d["deficit_cost"])
end

# CLASS Buses -----------------------------------------------------------------------

function Buses(d::Dict{String,Any})
    assert_keys(d, BUSES_SCHEMA; label = "buses")
    assert_types!(d, BUSES_SCHEMA; label = "buses")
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

# HELPERS --------------------------------------------------------------------------

function __build_bus_entities!(d::Dict{String,Any}, e::CompositeException)::Bool
    buses = d["entities"]
    entities = Bus[]
    valid = true
    for i in eachindex(buses)
        entity = Bus(buses[i], e)
        if entity !== nothing
            push!(entities, entity)
        end
        valid = valid && entity !== nothing
    end
    d["entities"] = entities
    return valid
end

function __build_buses!(d::Dict{String,Any}, e::CompositeException)::Bool
    valid_key_types = __validate_buses_main_key_type!(d, e)
    if !valid_key_types
        return false
    end

    buses_d = d["buses"]

    valid_key_types = __validate_buses_keys_types_before_build!(buses_d, e)
    if !valid_key_types
        return false
    end

    d["buses"] = Buses(buses_d, e)
    return d["buses"] !== nothing
end

function __cast_buses_internals_from_files!(
    d::Dict{String,Any}, e::CompositeException
)::Bool
    return __cast_system_entities_content!(d, "buses", e)
end
