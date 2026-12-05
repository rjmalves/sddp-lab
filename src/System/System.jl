module System

using JSON
using CSV
using DataFrames
using Graphs

using ..Lab
using ..Utils

import Base: length

# TYPES ------------------------------------------------------------------------

"""
    SystemEntity

Abstract base type for all physical power system components (buses, hydros,
thermals, etc.). Every concrete entity type provides `get_id` and `get_params`
methods.
"""
abstract type SystemEntity end

"""
    Bus <: SystemEntity

Represents a load bus (electrical node) in the power system.

# Fields

  - `id`: Unique integer identifier.
  - `name`: Human-readable name.
  - `deficit_cost`: Penalty cost for unserved energy at this bus (currency/MWh).

See also: [`Buses`](@ref), [`get_buses`](@ref)
"""
struct Bus <: SystemEntity
    id::Integer
    name::String
    deficit_cost::Real
end

"""
    Line <: SystemEntity

Represents a transmission line connecting two buses.

# Fields

  - `id`: Unique integer identifier.
  - `name`: Human-readable name.
  - `source_bus_id`: ID of the sending-end bus.
  - `target_bus_id`: ID of the receiving-end bus.
  - `capacity`: Maximum power flow capacity (MW).
  - `exchange_penalty`: Penalty cost per MW of exchange (currency/MWh).

See also: [`Lines`](@ref), [`get_lines`](@ref)
"""
struct Line <: SystemEntity
    id::Integer
    name::String
    source_bus_id::Integer
    target_bus_id::Integer
    capacity::Real
    exchange_penalty::Real
end

"""
    Hydro <: SystemEntity

Represents a hydro power plant with reservoir storage.

# Fields

  - `id`: Unique integer identifier.
  - `downstream_id`: ID of the immediately downstream hydro (0 = none).
  - `name`: Human-readable name.
  - `bus_id`: ID of the bus to which this plant is connected.
  - `productivity`: Power conversion factor (MW·s/hm³).
  - `initial_storage`: Reservoir storage at the start of the horizon (hm³).
  - `min_storage`: Minimum operational storage (hm³).
  - `max_storage`: Maximum reservoir capacity (hm³).
  - `min_generation`: Minimum turbine generation (MW).
  - `max_generation`: Maximum turbine generation / installed capacity (MW).
  - `spillage_penalty`: Penalty cost for spilling water (currency/m³).

See also: [`Hydros`](@ref), [`get_hydros`](@ref), [`upstream`](@ref),
[`downstream`](@ref)
"""
struct Hydro <: SystemEntity
    id::Integer
    downstream_id::Integer
    name::String
    bus_id::Integer
    productivity::Real
    initial_storage::Real
    min_storage::Real
    max_storage::Real
    min_generation::Real
    max_generation::Real
    spillage_penalty::Real
end

"""
    Thermal <: SystemEntity

Represents a thermal power plant (gas, coal, nuclear, etc.).

# Fields

  - `id`: Unique integer identifier.
  - `name`: Human-readable name.
  - `bus_id`: ID of the bus to which this plant is connected.
  - `min_generation`: Minimum output when committed (MW).
  - `max_generation`: Installed / maximum output capacity (MW).
  - `cost`: Variable generation cost (currency/MWh).

See also: [`Thermals`](@ref), [`get_thermals`](@ref)
"""
struct Thermal <: SystemEntity
    id::Integer
    name::String
    bus_id::Integer
    min_generation::Real
    max_generation::Real
    cost::Real
end

"""
    SystemEntitySet

Abstract base type for collections of [`SystemEntity`](@ref) objects. Provides
`get_ids`, `length`, and `get_params_df` methods.
"""
abstract type SystemEntitySet end

"""
    Buses <: SystemEntitySet

Collection of all [`Bus`](@ref) entities in the power system.

# Fields

  - `entities`: Vector of [`Bus`](@ref) objects.

See also: [`get_buses`](@ref), [`get_buses_entities`](@ref)
"""
struct Buses <: SystemEntitySet
    entities::Vector{Bus}
end

"""
    Lines <: SystemEntitySet

Collection of all [`Line`](@ref) entities (transmission lines) in the system.

# Fields

  - `entities`: Vector of [`Line`](@ref) objects.

See also: [`get_lines`](@ref), [`get_lines_entities`](@ref)
"""
struct Lines <: SystemEntitySet
    entities::Vector{Line}
end

"""
    Hydros <: SystemEntitySet

Collection of all [`Hydro`](@ref) plant entities, along with the directed
cascade topology graph.

# Fields

  - `entities`: Vector of [`Hydro`](@ref) objects.
  - `topology`: Directed graph (`DiGraph`) encoding upstream/downstream
    relationships; node indices correspond to hydro IDs.

See also: [`get_hydros`](@ref), [`upstream`](@ref), [`downstream`](@ref)
"""
struct Hydros <: SystemEntitySet
    entities::Vector{Hydro}
    topology::DiGraph
end

"""
    Thermals <: SystemEntitySet

Collection of all [`Thermal`](@ref) plant entities in the system.

# Fields

  - `entities`: Vector of [`Thermal`](@ref) objects.

See also: [`get_thermals`](@ref), [`get_thermals_entities`](@ref)
"""
struct Thermals <: SystemEntitySet
    entities::Vector{Thermal}
end

"""
    SystemData <: InputModule

Root container for all power system topology and component data. Produced by
parsing the `system.jsonc` file referenced in `main.jsonc`.

# Fields

  - `buses`: [`Buses`](@ref) collection.
  - `lines`: [`Lines`](@ref) collection.
  - `hydros`: [`Hydros`](@ref) collection (includes cascade topology).
  - `thermals`: [`Thermals`](@ref) collection.

See also: [`get_system`](@ref), [`get_buses`](@ref), [`get_hydros`](@ref)
"""
struct SystemData <: InputModule
    buses::Buses
    lines::Lines
    hydros::Hydros
    thermals::Thermals
end

# GENERAL METHODS ------------------------------------------------------------------------

"""
    get_id(se) -> Integer

Return the unique integer ID of a [`SystemEntity`](@ref).
"""
function get_id(se::SystemEntity)::Integer end

"""
    get_params(se) -> Dict{String,Any}

Return a dictionary of entity-specific parameters for a [`SystemEntity`](@ref).
"""
function get_params(se::SystemEntity)::Dict{String,Any} end

"""
    get_ids(ses) -> Vector{Integer}

Return a vector of unique integer IDs for all entities in a
[`SystemEntitySet`](@ref).
"""
function get_ids(ses::SystemEntitySet)::Vector{Integer} end

"""
    length(ses::SystemEntitySet) -> Integer

Return the number of entities in a [`SystemEntitySet`](@ref).
"""
function length(ses::SystemEntitySet)::Integer end

"""
    get_params_df(ses) -> DataFrame

Return the parameters of all entities in a [`SystemEntitySet`](@ref) as a
`DataFrame`, with one row per entity.
"""
function get_params_df(ses::SystemEntitySet)::DataFrame end

# UTILS ------------------------------------------------------------------------

const ENTITIES_FILE_SCHEMA = [
    FieldRule("file", String),
    FieldRule("default_values", Dict{String,Any}; required = false),
]

function __fill_default_values!(
    entities::Vector{Dict{String,Any}}, default_values::Dict{String,Any}
)
    for e in entities
        for (k, v) in e
            if v === missing
                e[k] = default_values[k]
            end
        end
    end
end

function __load_entities_file!(d::Dict{String,Any}; label::String)
    haskey(d, "file") || return nothing
    assert_types!(d, ENTITIES_FILE_SCHEMA; label)
    rows = __dataframe_to_dict(read_csv(d["file"]))
    default_values = get(d, "default_values", Dict{String,Any}())
    __validate_required_default_values!(rows, default_values; label)
    __fill_default_values!(rows, default_values)
    d["entities"] = rows
    return nothing
end

# INTERNALS ------------------------------------------------------------------------

include("bus-validators.jl")
include("bus.jl")

include("line-validators.jl")
include("line.jl")

include("hydro-validators.jl")
include("hydro.jl")

include("thermal-validators.jl")
include("thermal.jl")

include("systemdata-validators.jl")
include("systemdata.jl")

export SystemData,
    SystemEntity,
    SystemEntitySet,
    Hydro,
    Hydros,
    Bus,
    Buses,
    Thermal,
    Thermals,
    Line,
    Lines,
    get_system,
    get_buses,
    get_buses_entities,
    get_hydros,
    get_hydros_entities,
    get_thermals,
    get_thermals_entities,
    get_lines,
    get_lines_entities,
    get_ids,
    downstream,
    upstream

end
