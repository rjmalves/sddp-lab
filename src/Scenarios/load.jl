
struct DeterministicLoadValue
    bus_id::Integer
    node_id::Integer
    value::Real
    block_name::String
end

function DeterministicLoadValue(d::Dict{String,Any})
    label = "Load"
    assert_keys(d, DETERMINISTIC_LOAD_VALUE_SCHEMA; label)
    assert_types!(d, DETERMINISTIC_LOAD_VALUE_SCHEMA; label)
    return DeterministicLoadValue(
        d["bus_id"], d["node_id"], d["value"], String(get(d, "block", ""))
    )
end

function DeterministicLoadValue(bus_id::Integer, node_id::Integer, value::Real)
    return DeterministicLoadValue(bus_id, node_id, value, "")
end

struct DeterministicLoad <: LoadScenarios
    values::Vector{DeterministicLoadValue}
end

function DeterministicLoad(d::Dict{String,Any})
    label = "Load"
    if haskey(d, "file")
        assert_types!(d, LOAD_FILE_SCHEMA; label)
        d["values"] = __dataframe_to_dict(read_csv(d["file"]))
    end
    assert_keys(d, DETERMINISTIC_LOAD_SCHEMA; label)
    assert_types!(d, DETERMINISTIC_LOAD_SCHEMA; label)
    return DeterministicLoad(
        DeterministicLoadValue[DeterministicLoadValue(v) for v in d["values"]]
    )
end

function check_consistency(load::DeterministicLoad)
    seen = Set{Tuple{Integer,Integer,String}}()
    for v in load.values
        triple = (v.bus_id, v.node_id, v.block_name)
        block_msg = v.block_name == "" ? "" : ", block='$(v.block_name)'"
        triple in seen && error(
            "Load - duplicate entry for (bus_id=$(v.bus_id), node_id=$(v.node_id)$block_msg)",
        )
        push!(seen, triple)
    end
    return nothing
end

function __get_load(bus_id::Integer, node_id::Integer, load::DeterministicLoad)::Real
    for value in load.values
        if value.bus_id == bus_id && value.node_id == node_id
            return value.value
        end
    end
    @warn "No load value found for bus_id=$bus_id at node_id=$node_id, defaulting to 0.0"
    return 0.0
end

function __get_load(
    bus_id::Integer, node_id::Integer, block_idx::Integer, load::DeterministicLoad
)::Real
    return __get_load(bus_id, node_id, load)
end

function __get_load_by_block_name(
    bus_id::Integer, node_id::Integer, block_name::String, load::DeterministicLoad
)::Real
    # A load given without `block` applies to every block of its node
    node_load = nothing
    for value in load.values
        if value.bus_id == bus_id && value.node_id == node_id
            value.block_name == block_name && return value.value
            value.block_name == "" && (node_load = value.value)
        end
    end
    node_load === nothing || return node_load
    if block_name != ""
        @warn "No load value found for bus_id=$bus_id, node_id=$node_id, block='$block_name', defaulting to 0.0"
    end
    return 0.0
end

function __get_ids(s::DeterministicLoad)
    return collect(Set(map(x -> x.bus_id, s.values)))
end

function length(s::DeterministicLoad)
    return length(__get_ids(s))
end
