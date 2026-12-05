# SCHEMA --------------------------------------------------------------------------------------

const SYSTEM_SCHEMA = [
    FieldRule("buses", Dict{String,Any}),
    FieldRule("lines", Dict{String,Any}),
    FieldRule("hydros", Dict{String,Any}),
    FieldRule("thermals", Dict{String,Any}),
]

# CLASS SystemData -----------------------------------------------------------------------

function SystemData(d::Dict{String,Any})
    label = "system"
    assert_keys(d, SYSTEM_SCHEMA; label)
    assert_types!(d, SYSTEM_SCHEMA; label)
    buses = Buses(d["buses"])
    lines = Lines(d["lines"])
    hydros = Hydros(d["hydros"])
    thermals = Thermals(d["thermals"])
    system = SystemData(buses, lines, hydros, thermals)
    check_consistency(system)
    return system
end

SystemData(filename::String) = SystemData(read_jsonc(filename))

# GENERAL METHODS --------------------------------------------------------------------------

"""
    get_system(files) -> SystemData

Extract the [`SystemData`](@ref) module from an `InputModule` vector.
"""
function get_system(f::Vector{InputModule})::SystemData
    return get_input_module(f, SystemData)
end

"""
    get_hydros(s) -> Hydros

Return the [`Hydros`](@ref) collection from a [`SystemData`](@ref) instance.
"""
function get_hydros(s::SystemData)::Hydros
    return s.hydros
end

"""
    get_hydros_entities(s) -> Vector{Hydro}

Return the vector of [`Hydro`](@ref) entities from a [`SystemData`](@ref) instance.
"""
function get_hydros_entities(s::SystemData)::Vector{Hydro}
    return s.hydros.entities
end

"""
    get_buses(s) -> Buses

Return the [`Buses`](@ref) collection from a [`SystemData`](@ref) instance.
"""
function get_buses(s::SystemData)::Buses
    return s.buses
end

"""
    get_buses_entities(s) -> Vector{Bus}

Return the vector of [`Bus`](@ref) entities from a [`SystemData`](@ref) instance.
"""
function get_buses_entities(s::SystemData)::Vector{Bus}
    return s.buses.entities
end

"""
    get_thermals(s) -> Thermals

Return the [`Thermals`](@ref) collection from a [`SystemData`](@ref) instance.
"""
function get_thermals(s::SystemData)::Thermals
    return s.thermals
end

"""
    get_thermals_entities(s) -> Vector{Thermal}

Return the vector of [`Thermal`](@ref) entities from a [`SystemData`](@ref) instance.
"""
function get_thermals_entities(s::SystemData)::Vector{Thermal}
    return s.thermals.entities
end

"""
    get_lines(s) -> Lines

Return the [`Lines`](@ref) collection from a [`SystemData`](@ref) instance.
"""
function get_lines(s::SystemData)::Lines
    return s.lines
end

"""
    get_lines_entities(s) -> Vector{Line}

Return the vector of [`Line`](@ref) entities from a [`SystemData`](@ref) instance.
"""
function get_lines_entities(s::SystemData)::Vector{Line}
    return s.lines.entities
end
