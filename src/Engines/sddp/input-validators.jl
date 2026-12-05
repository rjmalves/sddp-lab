const DIAGNOSTICS_SCHEMA = [
    FieldRule("run_numerical_report", Bool),
    FieldRule("warn_threshold", Real; constraints = [positive()]),
    FieldRule("halt_threshold", Real; constraints = [positive()]),
]

const SOLVER_CONFIG_SCHEMA = [
    FieldRule("name", String; constraints = [non_empty()]),
    FieldRule("attributes", Dict{String,Any}; required = false),
]

const ITERATION_LIMIT_SCHEMA = [
    FieldRule("num_iterations", Integer; constraints = [positive()])
]

const TIME_LIMIT_SCHEMA = [FieldRule("time_seconds", Integer; constraints = [positive()])]

const LOWER_BOUND_STABILITY_SCHEMA = [
    FieldRule("threshold", Real; constraints = [in_range_exclusive(0.0, 1.0)]),
    FieldRule("num_iterations", Integer; constraints = [positive()]),
]

const STATISTICAL_SCHEMA = [
    FieldRule("num_replications", Integer; constraints = [positive()]),
    FieldRule("iteration_period", Integer; constraints = [positive()]),
    FieldRule("z_score", Real; constraints = [positive()]),
]

const SIMULATION_STOPPING_SCHEMA = [
    FieldRule("replications", Integer; constraints = [positive()]),
    FieldRule("period", Integer; constraints = [positive()]),
]

const FIRST_STAGE_STOPPING_SCHEMA = [
    FieldRule("atol", Real; constraints = [positive()]),
    FieldRule("iterations", Integer; constraints = [positive()]),
]

const STOPPING_CHAIN_SCHEMA = [
    FieldRule("rules", Vector{Dict{String,Any}}; constraints = [non_empty()])
]

const CONVERGENCE_SCHEMA = [
    FieldRule("min_iterations", Integer; constraints = [positive()]),
    FieldRule("max_iterations", Integer; constraints = [positive()]),
]

const STOPPING_CRITERIA_LIST_SCHEMA = [
    FieldRule("stopping_criteria", Vector{Dict{String,Any}}; constraints = [non_empty()])
]

const AVAR_SCHEMA = [FieldRule("alpha", Real; constraints = [in_range(0.0, 1.0)])]

const CVAR_SCHEMA = [
    FieldRule("alpha", Real; constraints = [in_range(0.0, 1.0)]),
    FieldRule("lambda", Real; constraints = [in_range(0.0, 1.0)]),
]

const ENTROPIC_SCHEMA = [FieldRule("theta", Real; constraints = [positive()])]

const WASSERSTEIN_RM_SCHEMA = [
    FieldRule("alpha", Real; constraints = [in_range_exclusive(0.0, 1.0)])
]

const MODIFIED_CHI_SQUARED_SCHEMA = [
    FieldRule("radius", Real; constraints = [positive()]),
    FieldRule("minimum_std", Real; constraints = [in_range_exclusive(0.0, 1.0)]),
]

const CONVEX_COMBINATION_SCHEMA = [
    FieldRule("measures", Vector{Dict{String,Any}}; constraints = [non_empty()])
]

const CONVEX_MEASURE_SCHEMA = [
    FieldRule("weight", Float64), FieldRule("risk_measure", Dict{String,Any})
]

const BANDIT_DUALITY_SCHEMA = [FieldRule("handlers", Vector{Dict{String,Any}})]

const SDDP_SIMULATION_TASK_DEFINITION_SCHEMA = [
    FieldRule("num_simulated_series", Integer; constraints = [positive()]),
    FieldRule("parallel_scheme", Dict{String,Any}),
    FieldRule("sampling_scheme", Dict{String,Any}; required = false),
]

const SDDP_POLICY_TASK_DEFINITION_SCHEMA = [
    FieldRule("convergence", Dict{String,Any}),
    FieldRule("risk_measure", Dict{String,Any}),
    FieldRule("parallel_scheme", Dict{String,Any}),
    FieldRule("sampling_scheme", Dict{String,Any}; required = false),
    FieldRule("duality_handler", Dict{String,Any}; required = false),
    FieldRule("forward_pass", Dict{String,Any}; required = false),
    FieldRule("cut_type", Dict{String,Any}; required = false),
    FieldRule("scaling", Dict{String,Any}; required = false),
    FieldRule("logging", Dict{String,Any}; required = false),
]

const INSAMPLE_MC_SCHEMA = [
    FieldRule("max_depth", Integer; constraints = [positive()]),
    FieldRule("terminate_on_dummy_leaf", Bool),
]

const PSR_SAMPLING_SCHEMA = [FieldRule("num_samples", Integer; constraints = [positive()])]

const REVISITING_FORWARD_PASS_SCHEMA = [
    FieldRule("period", Integer; constraints = [positive()])
]

const REGULARIZED_FORWARD_PASS_SCHEMA = [FieldRule("rho", Real; constraints = [positive()])]

const INFLOW_PENALTY_SCHEMA = [FieldRule("penalty_cost", Real; constraints = [positive()])]

const VALIDATION_SCHEMA = [
    FieldRule("num_simulations", Integer; constraints = [positive()]),
    FieldRule("seed", Integer; constraints = [positive()]),
    FieldRule("branchings", Integer; constraints = [positive()]),
    FieldRule("parallel_scheme", Dict{String,Any}),
]

const DEBUG_CONFIG_SCHEMA = [
    FieldRule("write_subproblems", Bool; required = false),
    FieldRule("subproblem_nodes", Vector{Any}; required = false),
    FieldRule("subproblem_format", String; required = false),
    FieldRule("deterministic_equivalent", Bool; required = false),
    FieldRule("det_equiv_time_limit", Real; required = false, constraints = [positive()]),
]

const TRAINING_LOG_CONFIG_SCHEMA = [
    FieldRule("log_file", String; required = false),
    FieldRule("log_frequency", Integer; required = false, constraints = [positive()]),
    FieldRule("log_every_iteration", Bool; required = false),
    FieldRule("print_level", Integer; required = false, constraints = [in_range(0, 2)]),
]

const MODELING_SCHEMA = [
    FieldRule("inflow_non_negativity", Dict{String,Any}; required = false)
]

const SDDP_ENGINE_SCHEMA = [
    FieldRule("policy", Dict{String,Any}),
    FieldRule("simulation", Dict{String,Any}),
    FieldRule("diagnostics", Dict{String,Any}; required = false),
    FieldRule("solver", Dict{String,Any}; required = false),
    FieldRule("modeling", Dict{String,Any}; required = false),
    FieldRule("validation", Dict{String,Any}; required = false),
    FieldRule("debug", Dict{String,Any}; required = false),
]
