# SCHEMAS ----------------------------------------------------------------------------------

const AR_PARAMETERS_SCHEMA = [
    FieldRule("season", Int; constraints = [positive()]),
    FieldRule("coefficients", Vector{Float64}),
    FieldRule("residual_variance", Float64; constraints = [positive()]),
    FieldRule("scale_parameters", Vector{Float64}),
]

const UNIVARIATE_AR_SCHEMA = [
    FieldRule("id", Int; constraints = [positive()]),
    FieldRule("initial_values", Vector{Float64}),
    FieldRule("models", Vector{Dict{String,Any}}),
]

const AUTOREGRESSIVE_SCHEMA = [
    FieldRule("marginal_models", Vector{Dict{String,Any}}),
    FieldRule("copulas", Vector{Dict{String,Any}}),
]
