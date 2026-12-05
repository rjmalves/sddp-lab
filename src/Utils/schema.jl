# SCHEMA-BASED VALIDATION -----------------------------------------------------------------

"""
    FieldConstraint(name::String, predicate::Function)

A named predicate that validates a field value after type conversion.

# Fields

  - `name::String`: Human-readable description used in error messages (e.g., "positive", "in [0, 1]").
  - `predicate::Function`: A function `(value) -> Bool` that returns `true` when the value is valid.
"""
struct FieldConstraint
    name::String
    predicate::Function
end

"""
    FieldRule(key::String, type::DataType, required::Bool, constraints::Vector{FieldConstraint})

Declares the expected key name, type, optionality, and constraints for a single dictionary field.

# Fields

  - `key::String`: The dictionary key name.
  - `type::DataType`: The expected Julia type (conversion is attempted via `__parse_as_type!`).
  - `required::Bool`: Whether the key must be present in the dictionary.
  - `constraints::Vector{FieldConstraint}`: Predicates evaluated after successful type conversion.
"""
struct FieldRule
    key::String
    type::DataType
    required::Bool
    constraints::Vector{FieldConstraint}
end

"""
    FieldRule(key::String, type::DataType; required::Bool = true, constraints = FieldConstraint[])

Convenience constructor for `FieldRule` with keyword arguments for `required` and `constraints`.

# Examples

```julia
rule = FieldRule("alpha", Float64; required = true, constraints = [in_range(0, 1)])
```
"""
function FieldRule(
    key::String, type::DataType; required::Bool = true, constraints = FieldConstraint[]
)
    return FieldRule(
        key,
        type,
        required,
        if constraints isa Vector{FieldConstraint}
            constraints
        else
            Vector{FieldConstraint}(constraints)
        end,
    )
end

# PREDICATE FACTORIES ---------------------------------------------------------------------

"""
    positive()

Returns a `FieldConstraint` that checks `v > 0`.

# Examples

```julia
c = positive()
c.predicate(1)   # true
c.predicate(0)   # false
c.predicate(-1)  # false
```
"""
positive() = FieldConstraint("positive", v -> v > 0)

"""
    non_negative()

Returns a `FieldConstraint` that checks `v >= 0`.

# Examples

```julia
c = non_negative()
c.predicate(0)   # true
c.predicate(1)   # true
c.predicate(-1)  # false
```
"""
non_negative() = FieldConstraint("non-negative", v -> v >= 0)

"""
    in_range(lo, hi)

Returns a `FieldConstraint` that checks `lo <= v <= hi`.

# Examples

```julia
c = in_range(0, 1)
c.predicate(0.5)  # true
c.predicate(0)    # true
c.predicate(1.1)  # false
```
"""
in_range(lo, hi) = FieldConstraint("in [$lo, $hi]", v -> lo <= v <= hi)

"""
    in_range_exclusive(lo, hi)

Returns a `FieldConstraint` that checks `lo < v < hi`.

# Examples

```julia
c = in_range_exclusive(0, 1)
c.predicate(0.5)  # true
c.predicate(0)    # false
c.predicate(1)    # false
```
"""
in_range_exclusive(lo, hi) = FieldConstraint("in ($lo, $hi)", v -> lo < v < hi)

"""
    non_empty()

Returns a `FieldConstraint` that checks `length(v) > 0`.

# Examples

```julia
c = non_empty()
c.predicate("abc")  # true
c.predicate("")     # false
```
"""
non_empty() = FieldConstraint("non-empty", v -> length(v) > 0)

"""
    matches(regex::Regex)

Returns a `FieldConstraint` that checks the value fully matches the given regex.

# Examples

```julia
c = matches(r"^[a-z]+\$")
c.predicate("abc")  # true
c.predicate("ABC")  # false
c.predicate("")     # false
```
"""
function matches(regex::Regex)
    return FieldConstraint(
        "matching $(regex.pattern)", v -> begin
            m = match(regex, v)
            return m !== nothing && m.match == v
        end
    )
end
