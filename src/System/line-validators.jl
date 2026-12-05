# SCHEMA --------------------------------------------------------------------------------------

const LINE_SCHEMA = [
    FieldRule("id", Integer; constraints = [positive()]),
    FieldRule("name", String; constraints = [non_empty(), matches(r"^[\sa-zA-Z0-9_-]*$")]),
    FieldRule("source_bus_id", Integer),
    FieldRule("target_bus_id", Integer),
    FieldRule("capacity", Real; constraints = [positive()]),
    FieldRule("exchange_penalty", Real),
]

const LINES_SCHEMA = [FieldRule("entities", Vector{Dict{String,Any}})]

# CONSISTENCY ------------------------------------------------------------------------------

function check_consistency(lines::Lines)
    assert_unique(get_ids(lines), "Line ids")
    assert_unique([l.name for l in lines.entities], "Line names")
    return nothing
end
