
function InflowScenarios(d::Dict{String,Any})
    label = "inflow"
    assert_keys(d, INFLOW_SCENARIOS_SCHEMA; label)
    assert_types!(d, INFLOW_SCENARIOS_SCHEMA; label)
    sp_d = d["stochastic_process"]
    params = get(sp_d, "params", nothing)
    if params isa Dict{String,Any} && haskey(params, "file")
        assert_types!(params, SP_FILE_SCHEMA; label = "stochastic_process")
        merge!(params, read_jsonc(params["file"]))
    end
    sp = __single_object_factory(
        StochasticProcess, sp_d, AbstractStochasticProcess; label = "stochastic_process"
    )
    return InflowScenarios(sp)
end
