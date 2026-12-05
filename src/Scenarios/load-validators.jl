const LOAD_FILE_SCHEMA = [FieldRule("file", String)]

const DETERMINISTIC_LOAD_SCHEMA = [
    FieldRule("values", Vector{Dict{String,Any}}; constraints = [non_empty()])
]

const DETERMINISTIC_LOAD_VALUE_SCHEMA = [
    FieldRule("bus_id", Integer; constraints = [positive()]),
    FieldRule("node_id", Integer; constraints = [positive()]),
    FieldRule("value", Real),
]
