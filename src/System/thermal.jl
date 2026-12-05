# CLASS Thermal -----------------------------------------------------------------------

function Thermal(d::Dict{String,Any})
    label = "Thermal $(get(d, "id", "?"))"
    assert_keys(d, THERMAL_SCHEMA; label)
    assert_types!(d, THERMAL_SCHEMA; label)
    d["min_generation"] <= d["max_generation"] || error(
        "$label - max_generation ($(d["max_generation"])) must be >= min_generation ($(d["min_generation"]))",
    )
    return Thermal(
        d["id"], d["name"], d["bus_id"], d["min_generation"], d["max_generation"], d["cost"]
    )
end

# CLASS Thermals -----------------------------------------------------------------------

function Thermals(d::Dict{String,Any})
    label = "thermals"
    __load_entities_file!(d; label)
    assert_keys(d, THERMALS_SCHEMA; label)
    assert_types!(d, THERMALS_SCHEMA; label)
    return Thermals(Thermal[Thermal(entity) for entity in d["entities"]])
end

# GENERAL METHODS --------------------------------------------------------------------------

function get_id(s::Thermal)::Integer
    return s.id
end

function get_params(s::Thermal)::Dict{String,Any}
    return Dict{String,Any}(
        "id" => s.id,
        "name" => s.name,
        "bus_id" => s.bus_id,
        "min_generation" => s.min_generation,
        "max_generation" => s.max_generation,
        "cost" => s.cost,
    )
end

function get_ids(ses::Thermals)::Vector{Integer}
    return [get_id(b) for b in ses.entities]
end

function length(ses::Thermals)::Integer
    return length(get_ids(ses))
end
