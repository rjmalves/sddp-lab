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

const KIND_SCHEMA = [FieldRule("kind", String), FieldRule("params", Dict{String,Any})]

function __single_object_factory(m::Module, d::Dict{String,Any}, T::Type; label::String)
    assert_keys(d, KIND_SCHEMA; label)
    assert_types!(d, KIND_SCHEMA; label)
    kind = d["kind"]
    isdefined(m, Symbol(kind)) || error("$label - Kind ($kind) not recognized")
    kt = getfield(m, Symbol(kind))
    (kt isa Type && kt <: T) || error("$label - Kind ($kind) is not a $T")
    return kt(d["params"])
end
