# SCHEMA --------------------------------------------------------------------------------------

const BUS_SCHEMA = [
    FieldRule("id", Integer; constraints = [positive()]),
    FieldRule("name", String; constraints = [non_empty(), matches(r"^[\sa-zA-Z0-9_-]*$")]),
    FieldRule("deficit_cost", Real; constraints = [positive()]),
]

const BUSES_SCHEMA = [FieldRule("entities", Vector{Dict{String,Any}})]

# CONSISTENCY ------------------------------------------------------------------------------

function check_consistency(buses::Buses)
    assert_unique(get_ids(buses), "Bus ids")
    assert_unique([b.name for b in buses.entities], "Bus names")
    return nothing
end
