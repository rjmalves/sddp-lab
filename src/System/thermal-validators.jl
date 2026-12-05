# SCHEMA --------------------------------------------------------------------------------------

const THERMAL_SCHEMA = [
    FieldRule("id", Integer; constraints = [positive()]),
    FieldRule("name", String; constraints = [non_empty(), matches(r"^[\sa-zA-Z0-9_-]*$")]),
    FieldRule("bus_id", Integer),
    FieldRule("min_generation", Real; constraints = [non_negative()]),
    FieldRule("max_generation", Real; constraints = [non_negative()]),
    FieldRule("cost", Real; constraints = [non_negative()]),
]

const THERMALS_SCHEMA = [FieldRule("entities", Vector{Dict{String,Any}})]

# CONSISTENCY ------------------------------------------------------------------------------

function check_consistency(thermals::Thermals)
    assert_unique(get_ids(thermals), "Thermal ids")
    assert_unique([t.name for t in thermals.entities], "Thermal names")
    return nothing
end
