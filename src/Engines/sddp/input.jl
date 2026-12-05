function DiagnosticsConfig(d::Dict{String,Any})
    label = "DiagnosticsConfig"
    assert_keys(d, DIAGNOSTICS_SCHEMA; label)
    assert_types!(d, DIAGNOSTICS_SCHEMA; label)
    halt, warn = d["halt_threshold"], d["warn_threshold"]
    halt >= warn ||
        error("$label - halt_threshold ($halt) must be >= warn_threshold ($warn)")
    return DiagnosticsConfig(d["run_numerical_report"], warn, halt)
end

const VALID_SUBPROBLEM_FORMATS = ["mof", "lp", "mps"]

function DebugConfig(d::Dict{String,Any})
    label = "DebugConfig"
    assert_types!(d, DEBUG_CONFIG_SCHEMA; label)
    fmt = get(d, "subproblem_format", "mof")
    fmt in VALID_SUBPROBLEM_FORMATS || error(
        "$label - subproblem_format ($fmt) must be one of: $(join(VALID_SUBPROBLEM_FORMATS, ", "))",
    )
    return DebugConfig(
        get(d, "write_subproblems", false),
        Vector{Any}(get(d, "subproblem_nodes", Any[])),
        fmt,
        get(d, "deterministic_equivalent", false),
        Float64(get(d, "det_equiv_time_limit", 60.0)),
    )
end

function SolverConfig(d::Dict{String,Any})
    label = "SolverConfig"
    assert_keys(d, SOLVER_CONFIG_SCHEMA; label)
    assert_types!(d, SOLVER_CONFIG_SCHEMA; label)
    return SolverConfig(d["name"], get(d, "attributes", Dict{String,Any}()))
end

function IterationLimit(d::Dict{String,Any})
    label = "IterationLimit"
    assert_keys(d, ITERATION_LIMIT_SCHEMA; label)
    assert_types!(d, ITERATION_LIMIT_SCHEMA; label)
    return IterationLimit(d["num_iterations"])
end

function TimeLimit(d::Dict{String,Any})
    label = "TimeLimit"
    assert_keys(d, TIME_LIMIT_SCHEMA; label)
    assert_types!(d, TIME_LIMIT_SCHEMA; label)
    return TimeLimit(d["time_seconds"])
end

function LowerBoundStability(d::Dict{String,Any})
    label = "LowerBoundStability"
    assert_keys(d, LOWER_BOUND_STABILITY_SCHEMA; label)
    assert_types!(d, LOWER_BOUND_STABILITY_SCHEMA; label)
    return LowerBoundStability(d["threshold"], d["num_iterations"])
end

function Statistical(d::Dict{String,Any})
    label = "Statistical"
    assert_keys(d, STATISTICAL_SCHEMA; label)
    assert_types!(d, STATISTICAL_SCHEMA; label)
    return Statistical(d["num_replications"], d["iteration_period"], d["z_score"])
end

function SimulationStopping(d::Dict{String,Any})
    label = "SimulationStopping"
    assert_keys(d, SIMULATION_STOPPING_SCHEMA; label)
    assert_types!(d, SIMULATION_STOPPING_SCHEMA; label)
    return SimulationStopping(d["replications"], d["period"])
end

function FirstStageStopping(d::Dict{String,Any})
    label = "FirstStageStopping"
    assert_keys(d, FIRST_STAGE_STOPPING_SCHEMA; label)
    assert_types!(d, FIRST_STAGE_STOPPING_SCHEMA; label)
    return FirstStageStopping(d["atol"], d["iterations"])
end

function StoppingChain(d::Dict{String,Any})
    label = "StoppingChain"
    assert_keys(d, STOPPING_CHAIN_SCHEMA; label)
    assert_types!(d, STOPPING_CHAIN_SCHEMA; label)
    rules = StoppingCriteria[
        __single_object_factory(
            @__MODULE__, r, StoppingCriteria; label = "$label rules[$i]"
        ) for (i, r) in enumerate(d["rules"])
    ]
    return StoppingChain(rules)
end

function Convergence(d::Dict{String,Any})
    label = "Convergence"
    assert_keys(d, ["min_iterations", "max_iterations", "stopping_criteria"]; label)
    assert_types!(d, CONVERGENCE_SCHEMA; label)
    lo, hi = d["min_iterations"], d["max_iterations"]
    hi >= lo || error("$label - max_iterations ($hi) must be >= min_iterations ($lo)")
    criteria = if d["stopping_criteria"] isa Dict{String,Any}
        StoppingCriteria[__single_object_factory(
            @__MODULE__,
            d["stopping_criteria"],
            StoppingCriteria;
            label = "stopping_criteria",
        )]
    else
        assert_types!(d, STOPPING_CRITERIA_LIST_SCHEMA; label)
        StoppingCriteria[
            __single_object_factory(
                @__MODULE__, s, StoppingCriteria; label = "stopping_criteria[$i]"
            ) for (i, s) in enumerate(d["stopping_criteria"])
        ]
    end
    return Convergence(lo, hi, criteria)
end

Serial(::Dict{String,Any}) = Serial()

Asynchronous(::Dict{String,Any}) = Asynchronous()

Threaded(::Dict{String,Any}) = Threaded()

Expectation(::Dict{String,Any}) = Expectation()

WorstCase(::Dict{String,Any}) = WorstCase()

function AVaR(d::Dict{String,Any})
    label = "AVaR"
    assert_keys(d, AVAR_SCHEMA; label)
    assert_types!(d, AVAR_SCHEMA; label)
    return AVaR(d["alpha"])
end

function CVaR(d::Dict{String,Any})
    label = "CVaR"
    assert_keys(d, CVAR_SCHEMA; label)
    assert_types!(d, CVAR_SCHEMA; label)
    return CVaR(d["alpha"], d["lambda"])
end

function Entropic(d::Dict{String,Any})
    label = "Entropic"
    assert_keys(d, ENTROPIC_SCHEMA; label)
    assert_types!(d, ENTROPIC_SCHEMA; label)
    return Entropic(d["theta"])
end

function WassersteinRM(d::Dict{String,Any})
    label = "WassersteinRM"
    assert_keys(d, WASSERSTEIN_RM_SCHEMA; label)
    assert_types!(d, WASSERSTEIN_RM_SCHEMA; label)
    return WassersteinRM(d["alpha"])
end

function ModifiedChiSquared(d::Dict{String,Any})
    label = "ModifiedChiSquared"
    assert_keys(d, MODIFIED_CHI_SQUARED_SCHEMA; label)
    assert_types!(d, MODIFIED_CHI_SQUARED_SCHEMA; label)
    return ModifiedChiSquared(d["radius"], d["minimum_std"])
end

function ConvexCombination(d::Dict{String,Any})
    label = "ConvexCombination"
    assert_keys(d, CONVEX_COMBINATION_SCHEMA; label)
    assert_types!(d, CONVEX_COMBINATION_SCHEMA; label)
    measures = Tuple{Real,RiskMeasure}[]
    for (i, m) in enumerate(d["measures"])
        m_label = "$label measures[$i]"
        assert_keys(m, CONVEX_MEASURE_SCHEMA; label = m_label)
        assert_types!(m, CONVEX_MEASURE_SCHEMA; label = m_label)
        w = m["weight"]
        0.0 < w <= 1.0 || error("$m_label - weight ($w) must be in (0, 1]")
        rm = __single_object_factory(
            @__MODULE__, m["risk_measure"], RiskMeasure; label = "$m_label risk_measure"
        )
        push!(measures, (w, rm))
    end
    s = sum(first, measures)
    abs(s - 1.0) <= 1e-6 || error("$label - weights sum to $s, expected 1.0")
    return ConvexCombination(measures)
end

DefaultSampling(::Dict{String,Any}) = DefaultSampling()

function InSampleMC(d::Dict{String,Any})
    label = "InSampleMC"
    assert_keys(d, INSAMPLE_MC_SCHEMA; label)
    assert_types!(d, INSAMPLE_MC_SCHEMA; label)
    return InSampleMC(d["max_depth"], d["terminate_on_dummy_leaf"])
end

function PSRSampling(d::Dict{String,Any})
    label = "PSRSampling"
    assert_keys(d, PSR_SAMPLING_SCHEMA; label)
    assert_types!(d, PSR_SAMPLING_SCHEMA; label)
    return PSRSampling(d["num_samples"])
end

DefaultDuality(::Dict{String,Any}) = DefaultDuality()

ContinuousConicDualityHandler(::Dict{String,Any}) = ContinuousConicDualityHandler()

StrengthenedConicDualityHandler(::Dict{String,Any}) = StrengthenedConicDualityHandler()

LagrangianDualityHandler(::Dict{String,Any}) = LagrangianDualityHandler()

function BanditDualityHandler(d::Dict{String,Any})
    label = "BanditDualityHandler"
    assert_keys(d, BANDIT_DUALITY_SCHEMA; label)
    assert_types!(d, BANDIT_DUALITY_SCHEMA; label)
    n = length(d["handlers"])
    n >= 2 || error("$label - must have at least 2 handlers (got $n)")
    handlers = DualityHandler[
        __single_object_factory(
            @__MODULE__, h, DualityHandler; label = "$label handlers[$i]"
        ) for (i, h) in enumerate(d["handlers"])
    ]
    return BanditDualityHandler(handlers)
end

DefaultForwardPassStrategy(::Dict{String,Any}) = DefaultForwardPassStrategy()

function RevisitingForwardPassStrategy(d::Dict{String,Any})
    label = "RevisitingForwardPassStrategy"
    assert_keys(d, REVISITING_FORWARD_PASS_SCHEMA; label)
    assert_types!(d, REVISITING_FORWARD_PASS_SCHEMA; label)
    return RevisitingForwardPassStrategy(d["period"])
end

RiskAdjustedForwardPassStrategy(::Dict{String,Any}) = RiskAdjustedForwardPassStrategy()

function RegularizedForwardPassStrategy(d::Dict{String,Any})
    label = "RegularizedForwardPassStrategy"
    assert_keys(d, REGULARIZED_FORWARD_PASS_SCHEMA; label)
    assert_types!(d, REGULARIZED_FORWARD_PASS_SCHEMA; label)
    return RegularizedForwardPassStrategy(d["rho"])
end

SingleCut(::Dict{String,Any}) = SingleCut()

MultiCut(::Dict{String,Any}) = MultiCut()

NoScaling(::Dict{String,Any}) = NoScaling()

AutoScaling(::Dict{String,Any}) = AutoScaling()

function TrainingLogConfig(d::Dict{String,Any})
    assert_types!(d, TRAINING_LOG_CONFIG_SCHEMA; label = "TrainingLogConfig")
    return TrainingLogConfig(
        get(d, "log_file", ""),
        get(d, "log_frequency", 1),
        get(d, "log_every_iteration", false),
        get(d, "print_level", 1),
    )
end

function SDDPPolicyTaskDefinition(d::Dict{String,Any})
    label = "policy"
    assert_keys(d, SDDP_POLICY_TASK_DEFINITION_SCHEMA; label)
    assert_types!(d, SDDP_POLICY_TASK_DEFINITION_SCHEMA; label)
    slot(k, T) = __single_object_factory(@__MODULE__, d[k], T; label = "$label $k")
    opt(k, T, default) = haskey(d, k) ? slot(k, T) : default
    return SDDPPolicyTaskDefinition(
        Convergence(d["convergence"]),
        slot("risk_measure", RiskMeasure),
        slot("parallel_scheme", ParallelScheme),
        opt("sampling_scheme", SamplingScheme, DefaultSampling()),
        opt("duality_handler", DualityHandler, DefaultDuality()),
        opt("forward_pass", ForwardPassStrategy, DefaultForwardPassStrategy()),
        opt("cut_type", CutType, SingleCut()),
        opt("scaling", ScalingMode, NoScaling()),
        if haskey(d, "logging")
            TrainingLogConfig(d["logging"])
        else
            TrainingLogConfig("", 1, false, 1)
        end,
    )
end

function SDDPSimulationTaskDefinition(d::Dict{String,Any})
    label = "simulation"
    assert_keys(d, SDDP_SIMULATION_TASK_DEFINITION_SCHEMA; label)
    assert_types!(d, SDDP_SIMULATION_TASK_DEFINITION_SCHEMA; label)
    parallel = __single_object_factory(
        @__MODULE__, d["parallel_scheme"], ParallelScheme; label = "$label parallel_scheme"
    )
    sampling = if haskey(d, "sampling_scheme")
        __single_object_factory(
            @__MODULE__,
            d["sampling_scheme"],
            SamplingScheme;
            label = "$label sampling_scheme",
        )
    else
        DefaultSampling()
    end
    return SDDPSimulationTaskDefinition(d["num_simulated_series"], parallel, sampling)
end

function generate_stopping_rule(s::IterationLimit)::SDDP.AbstractStoppingRule
    return SDDP.IterationLimit(s.num_iterations)
end

function generate_stopping_rule(s::TimeLimit)::SDDP.AbstractStoppingRule
    return SDDP.TimeLimit(s.time_seconds)
end

function generate_stopping_rule(s::LowerBoundStability)::SDDP.AbstractStoppingRule
    return SDDP.BoundStalling(s.num_iterations, s.threshold)
end

function generate_stopping_rule(s::Statistical)::SDDP.AbstractStoppingRule
    return SDDP.Statistical(;
        num_replications = s.num_replications,
        iteration_period = s.iteration_period,
        z_score = s.z_score,
        disable_warning = true,
    )
end

function generate_stopping_rule(s::SimulationStopping)::SDDP.AbstractStoppingRule
    return SDDP.SimulationStoppingRule(; replications = s.replications, period = s.period)
end

function generate_stopping_rule(s::FirstStageStopping)::SDDP.AbstractStoppingRule
    return SDDP.FirstStageStoppingRule(; atol = s.atol, iterations = s.iterations)
end

function generate_stopping_rule(s::StoppingChain)::SDDP.AbstractStoppingRule
    inner_rules = [generate_stopping_rule(r) for r in s.rules]
    return SDDP.StoppingChain(inner_rules...)
end

function generate_parallel_scheme(::Serial)::SDDP.AbstractParallelScheme
    return SDDP.Serial()
end

function generate_parallel_scheme(::Asynchronous)::SDDP.AbstractParallelScheme
    if Distributed.nprocs() == 1
        @warn(
            "Asynchronous parallel scheme requested but no distributed workers " *
                "are available. Use 'julia -p N' or 'Distributed.addprocs(N)' to " *
                "add workers. Running on the master process only.",
        )
    end
    return SDDP.Asynchronous()
end

function generate_parallel_scheme(::Threaded)::SDDP.AbstractParallelScheme
    if Threads.nthreads() == 1
        @warn "Threaded parallel scheme requested but Julia was started with only 1 thread. Use 'julia --threads N' for parallelism."
    end
    return SDDP.Threaded()
end

function generate_risk_measure(::Expectation)::SDDP.AbstractRiskMeasure
    return SDDP.Expectation()
end

function generate_risk_measure(::WorstCase)::SDDP.AbstractRiskMeasure
    return SDDP.WorstCase()
end

function generate_risk_measure(r::AVaR)::SDDP.AbstractRiskMeasure
    return SDDP.AVaR(r.alpha)
end

function generate_risk_measure(r::CVaR)::SDDP.AbstractRiskMeasure
    return SDDP.EAVaR(; beta = r.alpha, lambda = (1 - r.lambda))
end

function generate_risk_measure(r::Entropic)::SDDP.AbstractRiskMeasure
    return SDDP.Entropic(r.theta)
end

function generate_risk_measure(r::WassersteinRM)::SDDP.AbstractRiskMeasure
    optimizer = _find_available_optimizer()
    return SDDP.Wasserstein(x -> sum(abs, x), optimizer; alpha = r.alpha)
end

function _find_available_optimizer()
    for mod_name in (:HiGHS, :GLPK)
        try
            mod = Base.require(Main, mod_name)
            return mod.Optimizer
        catch
        end
    end
    return error(
        "WassersteinRM risk measure requires an LP solver but none could be found. " *
        "Install one: `import Pkg; Pkg.add(\"HiGHS\")`",
    )
end

function generate_risk_measure(r::ModifiedChiSquared)::SDDP.AbstractRiskMeasure
    return SDDP.ModifiedChiSquared(r.radius; minimum_std = r.minimum_std)
end

function generate_risk_measure(r::ConvexCombination)::SDDP.AbstractRiskMeasure
    sddp_measures = Tuple{Float64,SDDP.AbstractRiskMeasure}[
        (Float64(w), generate_risk_measure(rm)) for (w, rm) in r.measures
    ]
    return SDDP.ConvexCombination(sddp_measures...)
end

function generate_sampling_scheme(::DefaultSampling)::SDDP.AbstractSamplingScheme
    return SDDP.InSampleMonteCarlo()
end

function generate_sampling_scheme(
    ::DefaultSampling, graph_size::Integer
)::SDDP.AbstractSamplingScheme
    return SDDP.InSampleMonteCarlo(;
        max_depth = graph_size, terminate_on_dummy_leaf = false
    )
end

function generate_sampling_scheme(s::InSampleMC)::SDDP.AbstractSamplingScheme
    return SDDP.InSampleMonteCarlo(;
        max_depth = s.max_depth, terminate_on_dummy_leaf = s.terminate_on_dummy_leaf
    )
end

function generate_sampling_scheme(s::InSampleMC, ::Integer)::SDDP.AbstractSamplingScheme
    return generate_sampling_scheme(s)
end

function generate_sampling_scheme(s::PSRSampling)::SDDP.AbstractSamplingScheme
    return SDDP.PSRSamplingScheme(s.num_samples)
end

function generate_sampling_scheme(s::PSRSampling, ::Integer)::SDDP.AbstractSamplingScheme
    return generate_sampling_scheme(s)
end

function generate_duality_handler(
    ::ContinuousConicDualityHandler
)::SDDP.AbstractDualityHandler
    return SDDP.ContinuousConicDuality()
end

function generate_duality_handler(
    ::StrengthenedConicDualityHandler
)::SDDP.AbstractDualityHandler
    return SDDP.StrengthenedConicDuality()
end

function generate_duality_handler(::LagrangianDualityHandler)::SDDP.AbstractDualityHandler
    return SDDP.LagrangianDuality()
end

function generate_duality_handler(h::BanditDualityHandler)::SDDP.AbstractDualityHandler
    inner = [generate_duality_handler(ih) for ih in h.handlers]
    return SDDP.BanditDuality(inner...)
end

function generate_forward_pass(::DefaultForwardPassStrategy)::SDDP.AbstractForwardPass
    return SDDP.DefaultForwardPass()
end

function generate_forward_pass(f::RevisitingForwardPassStrategy)::SDDP.AbstractForwardPass
    return SDDP.RevisitingForwardPass(f.period)
end

function generate_forward_pass(::RiskAdjustedForwardPassStrategy)::SDDP.AbstractForwardPass
    return SDDP.RiskAdjustedForwardPass(;
        forward_pass = SDDP.DefaultForwardPass(),
        risk_measure = SDDP.AVaR(0.5),
        resampling_probability = 0.5,
    )
end

function generate_forward_pass(f::RegularizedForwardPassStrategy)::SDDP.AbstractForwardPass
    return SDDP.RegularizedForwardPass(; rho = f.rho)
end

function generate_cut_type(::SingleCut)::SDDP.CutType
    return SDDP.SINGLE_CUT
end

function generate_cut_type(::MultiCut)::SDDP.CutType
    return SDDP.MULTI_CUT
end
