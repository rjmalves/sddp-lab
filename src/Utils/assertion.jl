# ASSERTIONS ------------------------------------------------------------------------------

function assert_keys(d::Dict, keys::Vector{String}; label::String = "")
    prefix = isempty(label) ? "" : "$label - "
    for k in keys
        haskey(d, k) || error("$(prefix)key '$k' not found")
    end
    return nothing
end

function assert_keys(d::Dict, schema::Vector{FieldRule}; label::String = "")
    return assert_keys(d, [r.key for r in schema if r.required]; label)
end

function assert_types!(d::Dict, schema::Vector{FieldRule}; label::String = "")
    prefix = isempty(label) ? "" : "$label - "
    for rule in schema
        haskey(d, rule.key) || continue
        err = __parse_as_type!(d, rule.key, rule.type)
        err === nothing || error("$(prefix)$(err.msg)")
        value = d[rule.key]
        for c in rule.constraints
            c.predicate(value) || error("$(prefix)$(rule.key) ($value) must be $(c.name)")
        end
    end
    return nothing
end

function assert_unique(values::AbstractVector, what::String)
    allunique(values) || error("$what must be unique")
    return nothing
end
