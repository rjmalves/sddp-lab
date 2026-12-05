# FORM VALIDATORS --------------------------------------------------------------------------

function __validate_keys!(d::Dict, keys::Vector{String}, e::CompositeException)::Bool
    valid = true
    for k in keys
        valid_k = haskey(d, k)
        valid_k || push!(e, ErrorException("Key '$k' not found in dictionary"))
        valid = valid && valid_k
    end

    return valid
end

function __validate_key_types!(
    d::Dict, keys::Vector{String}, types::Vector{<:Type}, e::CompositeException
)::Bool
    valid = true
    for (k, t) in zip(keys, types)
        aux = __parse_as_type!(d, k, t)
        valid_t = !(typeof(aux) <: Exception)
        valid_t || push!(e, aux)
        valid = valid && valid_t
    end

    return valid
end

function __validate_kind_params_keys!(d::Dict, e::CompositeException)::Bool
    keys = ["kind", "params"]
    keys_types = [String, Dict{String,Any}]
    valid_keys = __validate_keys!(d, keys, e)
    valid_types = valid_keys && __validate_key_types!(d, keys, keys_types, e)
    return valid_types
end

# FILE VALIDATORS --------------------------------------------------------------------------

function __validate_file!(path::String)
    isfile(path) || error("$path not found!")
    return nothing
end

function __validate_directory!(path::String)
    isdir(path) || error("$path not found!")
    return nothing
end

# DATAFRAME VALIDATORS ---------------------------------------------------------------------

function __dataframe_to_dict(df::DataFrame)::Vector{Dict{String,Any}}
    columns = names(df)
    d::Vector{Dict{String,Any}} = []
    for i in 1:nrow(df)
        push!(d, Dict{String,Any}(name => df[i, name] for name in columns))
    end

    return d
end

function __validate_required_default_values!(
    entities::Vector{Dict{String,Any}}, default_values::Dict{String,Any}; label::String = ""
)
    prefix = isempty(label) ? "" : "$label - "
    for entity in entities, (k, v) in entity
        (v === missing && !haskey(default_values, k)) || continue
        error("$(prefix)Key '$k' requires a default value")
    end
    return nothing
end

# HELPERS ----------------------------------------------------------------------------------

function __parse_as_type!(d::Dict, k::String, t::Type)
    typeof(d[k]) == t && return nothing
    try
        __try_conversion!(d, k, t)
        return nothing
    catch
        v = d[k]
        return ErrorException("Key '$k' ($v) can't be converted to $t")
    end
end

function __try_conversion!(d::Dict, k::String, t::Type)
    return d[k] = convert(t, d[k])
end

function __try_conversion!(d::Dict, k::String, t::Type{String})
    return d[k] = string(d[k])
end

function __try_conversion!(d::Dict, k::String, t::Union{Type{DateTime},Type{Date}})
    if t === DateTime
        return d[k] = DateTime(d[k])
    else
        return d[k] = Date(d[k])
    end
end

function __try_conversion!(d::Dict, k::String, t::Type{Matrix{T}} where {T})
    aux = stack(d[k]; dims = 1)
    return d[k] = convert(t, aux)
end
