# CLASS Hydro -----------------------------------------------------------------------

function Hydro(d::Dict{String,Any})
    label = "Hydro $(get(d, "id", "?"))"
    assert_keys(d, HYDRO_SCHEMA; label)
    assert_types!(d, HYDRO_SCHEMA; label)
    d["min_storage"] <= d["max_storage"] || error(
        "$label - max_storage ($(d["max_storage"])) must be >= min_storage ($(d["min_storage"]))",
    )
    d["min_storage"] <= d["initial_storage"] <= d["max_storage"] || error(
        "$label - initial_storage ($(d["initial_storage"])) not in [$(d["min_storage"]), $(d["max_storage"])]",
    )
    d["min_generation"] <= d["max_generation"] || error(
        "$label - max_generation ($(d["max_generation"])) must be >= min_generation ($(d["min_generation"]))",
    )
    return Hydro(
        d["id"],
        d["downstream_id"],
        d["name"],
        d["bus_id"],
        d["productivity"],
        d["initial_storage"],
        d["min_storage"],
        d["max_storage"],
        d["min_generation"],
        d["max_generation"],
        d["spillage_penalty"],
    )
end

# CLASS Hydros -----------------------------------------------------------------------

function Hydros(d::Dict{String,Any})
    label = "hydros"
    __load_entities_file!(d; label)
    assert_keys(d, HYDROS_SCHEMA; label)
    assert_types!(d, HYDROS_SCHEMA; label)
    entities = Hydro[Hydro(entity) for entity in d["entities"]]
    return Hydros(entities, __hydro_topology(entities))
end

function __hydro_topology(entities::Vector{Hydro})::DiGraph
    g = DiGraph(length(entities))
    for h in entities
        h.downstream_id == 0 || add_edge!(g, h.id, h.downstream_id)
    end
    return g
end

# GENERAL METHODS --------------------------------------------------------------------------

function get_id(s::Hydro)::Integer
    return s.id
end

function get_params(s::Hydro)::Dict{String,Any}
    return Dict{String,Any}(
        "id" => s.id,
        "downstream_id" => s.downstream_id,
        "name" => s.name,
        "bus_id" => s.bus_id,
        "productivity" => s.productivity,
        "initial_storage" => s.initial_storage,
        "min_storage" => s.min_storage,
        "max_storage" => s.max_storage,
        "min_generation" => s.min_generation,
        "max_generation" => s.max_generation,
        "spillage_penalty" => s.spillage_penalty,
    )
end

function get_ids(ses::Hydros)::Vector{Integer}
    return [get_id(b) for b in ses.entities]
end

function length(ses::Hydros)::Integer
    return length(get_ids(ses))
end

# HELPER METHODS ---------------------------------------------------------------------------

"""
    upstream(id, hydros) -> Union{Nothing, SubArray}

Return a view of the upstream [`Hydro`](@ref) plants for the plant with the
given `id`, or `nothing` if the plant has no upstream neighbors.

# Arguments

  - `id`: Integer ID of the hydro plant.
  - `hydros`: A [`Hydros`](@ref) collection with the cascade topology graph.

See also: [`downstream`](@ref), [`Hydros`](@ref)
"""
function upstream(id::Integer, hydros::Hydros)
    upstream_ids = inneighbors(hydros.topology, id)
    return length(upstream_ids) == 0 ? nothing : @view hydros.entities[upstream_ids]
end

"""
    downstream(id, hydros) -> Union{Nothing, SubArray}

Return a view of the immediately downstream [`Hydro`](@ref) plant for the plant
with the given `id`, or `nothing` if the plant has no downstream neighbor.

# Arguments

  - `id`: Integer ID of the hydro plant.
  - `hydros`: A [`Hydros`](@ref) collection with the cascade topology graph.

See also: [`upstream`](@ref), [`Hydros`](@ref)
"""
function downstream(id::Integer, hydros::Hydros)
    downstream_id = outneighbors(hydros.topology, id)
    return length(downstream_id) == 0 ? nothing : @view hydros.entities[downstream_id[1]]
end
