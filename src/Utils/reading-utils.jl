# FILE READERS -------------------------------------------------------------------

"""
    __json_to_dict(json_obj)

Recursively convert JSON.Object to regular Dict{String,Any}.
This is needed because newer versions of JSON.jl return JSON.Object instead of Dict.
"""
function __json_to_dict(json_obj::JSON.Object)::Dict{String,Any}
    result = Dict{String,Any}()
    for (k, v) in pairs(json_obj)
        result[k] = __json_to_dict(v)
    end
    return result
end

function __json_to_dict(arr::AbstractVector)::Vector{Any}
    return [__json_to_dict(x) for x in arr]
end

function __json_to_dict(x::T)::T where {T}
    return x
end

function read_jsonc(filename::String)::Dict{String,Any}
    __validate_file!(filename)
    return open(filename) do io
        lines = readlines(io)
        lines .= replace.(lines, r"(?<!\\)//.*" => "")
        json_obj = JSON.parse(join(lines, "\n"))
        return __json_to_dict(json_obj)
    end
end

function read_csv(filename::String)::DataFrame
    __validate_file!(filename)
    return DataFrame(
        CSV.File(
            filename;
            normalizenames = true,
            stripwhitespace = true,
            missingstring = "-",
            stringtype = String,
        ),
    )
end

# HELPERS -------------------------------------------------------------------

function __single_object_factory(
    m::Module, factory_d::Dict{String,Any}, e::CompositeException
)
    valid_key_types = __validate_kind_params_keys!(factory_d, e)
    if !valid_key_types
        return nothing
    end

    kind = factory_d["kind"]
    params = factory_d["params"]

    kind_type = nothing
    try
        kind_type = getfield(m, Symbol(kind))
    catch
        push!(e, AssertionError("Kind ($kind) not recognized"))
    end

    kind_obj = nothing
    if kind_type !== nothing
        kind_obj = kind_type(params, e)
    end

    return kind_obj
end

function __kind_factory!(
    m::Module, d::Dict{String,Any}, key::String, e::CompositeException
)::Bool
    factory_d = d[key]

    valid = true
    if typeof(factory_d) === Vector{Dict{String,Any}}
        result = []
        for f in factory_d
            obj = __single_object_factory(m, f, e)
            valid = valid && obj !== nothing
            if valid
                push!(result, obj)
            end
        end
    else
        result = __single_object_factory(m, factory_d, e)
        valid = result !== nothing
    end

    d[key] = result
    return valid
end
