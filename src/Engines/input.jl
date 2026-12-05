function SDDPEngine(d::Dict{String,Any})
    label = "SDDPEngine"
    assert_keys(d, SDDP_ENGINE_SCHEMA; label)
    assert_types!(d, SDDP_ENGINE_SCHEMA; label)
    modeling = get(d, "modeling", Dict{String,Any}())
    assert_types!(modeling, MODELING_SCHEMA; label = "modeling")
    return SDDPEngine(
        SDDPPolicyTaskDefinition(d["policy"]),
        SDDPSimulationTaskDefinition(d["simulation"]),
        if haskey(d, "diagnostics")
            DiagnosticsConfig(d["diagnostics"])
        else
            DiagnosticsConfig(false, 1e6, 1e10)
        end,
        if haskey(d, "solver")
            SolverConfig(d["solver"])
        else
            SolverConfig("HiGHS", Dict{String,Any}())
        end,
        if haskey(modeling, "inflow_non_negativity")
            __single_object_factory(
                @__MODULE__,
                modeling["inflow_non_negativity"],
                InflowNonNegativity;
                label = "inflow_non_negativity",
            )
        else
            InflowNone()
        end,
        haskey(d, "validation") ? OutOfSampleValidation(d["validation"]) : nothing,
        if haskey(d, "debug")
            DebugConfig(d["debug"])
        else
            DebugConfig(false, Any[], "mof", false, 60.0)
        end,
    )
end

InflowNone(::Dict{String,Any}) = InflowNone()

InflowTruncation(::Dict{String,Any}) = InflowTruncation()

function InflowPenalty(d::Dict{String,Any})
    label = "InflowPenalty"
    assert_keys(d, INFLOW_PENALTY_SCHEMA; label)
    assert_types!(d, INFLOW_PENALTY_SCHEMA; label)
    return InflowPenalty(d["penalty_cost"])
end

function InflowTruncationWithPenalty(d::Dict{String,Any})
    label = "InflowTruncationWithPenalty"
    assert_keys(d, INFLOW_PENALTY_SCHEMA; label)
    assert_types!(d, INFLOW_PENALTY_SCHEMA; label)
    return InflowTruncationWithPenalty(d["penalty_cost"])
end

function OutOfSampleValidation(d::Dict{String,Any})
    label = "validation"
    assert_keys(d, VALIDATION_SCHEMA; label)
    assert_types!(d, VALIDATION_SCHEMA; label)
    parallel = __single_object_factory(
        @__MODULE__, d["parallel_scheme"], ParallelScheme; label = "$label parallel_scheme"
    )
    return OutOfSampleValidation(d["num_simulations"], d["seed"], d["branchings"], parallel)
end
