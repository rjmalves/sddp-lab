# SCHEMA --------------------------------------------------------------------------------------

const HYDRO_SCHEMA = [
    FieldRule("id", Integer; constraints = [positive()]),
    FieldRule("downstream_id", Integer; constraints = [non_negative()]),
    FieldRule("name", String; constraints = [non_empty(), matches(r"^[\sa-zA-Z0-9_-]*$")]),
    FieldRule("bus_id", Integer),
    FieldRule("productivity", Real; constraints = [non_negative()]),
    FieldRule("initial_storage", Real; constraints = [non_negative()]),
    FieldRule("min_storage", Real; constraints = [non_negative()]),
    FieldRule("max_storage", Real; constraints = [non_negative()]),
    FieldRule("min_generation", Real; constraints = [non_negative()]),
    FieldRule("max_generation", Real; constraints = [non_negative()]),
    FieldRule("spillage_penalty", Real; constraints = [non_negative()]),
]

const HYDROS_SCHEMA = [FieldRule("entities", Vector{Dict{String,Any}})]

# CONSISTENCY ------------------------------------------------------------------------------

function check_consistency(hydros::Hydros)
    assert_unique(get_ids(hydros), "Hydro ids")
    assert_unique([h.name for h in hydros.entities], "Hydro names")
    is_cyclic(hydros.topology) && error("Hydro topology must be a DAG")
    return nothing
end
