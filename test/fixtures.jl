using JSON: JSON

# Shared builders for task dicts and a fast, isolated copy of the 1dtoy example.

__kind_params(kind::String, params::Dict = Dict{String,Any}()) =
    convert(Dict{String,Any}, Dict("kind" => kind, "params" => params))

function _create_result_dict_taskdata(;
    path::String = "out/policy", save::Bool = true, format::String = "AnyFormat"
)::Dict
    return convert(
        Dict{String,Any},
        Dict("save" => save, "path" => path, "format" => __kind_params(format)),
    )
end

function _create_policy_params_dict(;
    min_iterations::Int = 10,
    max_iterations::Int = 100,
    stopping_criteria::Dict = __kind_params(
        "LowerBoundStability",
        Dict{String,Any}("threshold" => 0.05, "num_iterations" => 5),
    ),
    risk_measure::Dict = __kind_params("Expectation"),
    results::Dict = _create_result_dict_taskdata(),
)::Dict
    return convert(
        Dict{String,Any},
        Dict(
            "results" => results,
            "convergence" => Dict{String,Any}(
                "min_iterations" => min_iterations,
                "max_iterations" => max_iterations,
                "stopping_criteria" => stopping_criteria,
            ),
            "risk_measure" => risk_measure,
            "parallel_scheme" => __kind_params("Serial"),
        ),
    )
end

function _create_policy_dict(params_dict::Dict)::Dict
    return convert(Dict{String,Any}, Dict("kind" => "Policy", "params" => params_dict))
end

function _create_simulation_policy_path_dict(
    load::Bool, path::String, format::Dict{String,Any}
)::Dict
    return convert(
        Dict{String,Any}, Dict("load" => load, "path" => path, "format" => format)
    )
end

function _create_simulation_params_dict(
    policy_dict::Dict;
    num_simulated_series::Int = 500,
    results::Dict = _create_result_dict_taskdata(),
)::Dict
    return convert(
        Dict{String,Any},
        Dict(
            "num_simulated_series" => num_simulated_series,
            "policy" => policy_dict,
            "results" => results,
            "parallel_scheme" => __kind_params("Serial"),
        ),
    )
end

function _create_simulation_dict(params_dict::Dict)::Dict
    return convert(
        Dict{String,Any}, Dict("kind" => "Simulation", "params" => params_dict)
    )
end

function _create_echo_dict(; save::Bool = true, path::String = "out/echo")::Dict
    return convert(
        Dict{String,Any},
        Dict(
            "kind" => "Echo",
            "params" => Dict{String,Any}(
                "results" => _create_result_dict_taskdata(; path = path, save = save)
            ),
        ),
    )
end

# FAST 1DTOY TASKS ---------------------------------------------------------------------

const FAST_MAX_ITERATIONS = 5
const FAST_NUM_SIMULATED_SERIES = 5

function _fast_policy_task(;
    format::String = "ParquetFormat",
    path::String = "out/policy",
    max_iterations::Int = FAST_MAX_ITERATIONS,
    stopping_criteria::Dict = __kind_params(
        "IterationLimit", Dict{String,Any}("num_iterations" => max_iterations)
    ),
    risk_measure::Dict = __kind_params("Expectation"),
)::Dict
    return _create_policy_dict(
        _create_policy_params_dict(;
            min_iterations = 1,
            max_iterations = max_iterations,
            stopping_criteria = stopping_criteria,
            risk_measure = risk_measure,
            results = _create_result_dict_taskdata(; path = path, format = format),
        ),
    )
end

function _fast_simulation_task(;
    format::String = "ParquetFormat",
    load::Bool = false,
    policy_path::String = "out/policy",
    path::String = "out/simulation",
)::Dict
    policy = _create_simulation_policy_path_dict(
        load, policy_path, __kind_params(format)
    )
    return _create_simulation_dict(
        _create_simulation_params_dict(
            policy;
            num_simulated_series = FAST_NUM_SIMULATED_SERIES,
            results = _create_result_dict_taskdata(; path = path, format = format),
        ),
    )
end

"""
    __write_1dtoy_tasks(case_dir, tasks)

Overwrite the `tasks.jsonc` of an already prepared 1dtoy copy.
"""
function __write_1dtoy_tasks(case_dir::String, tasks::Vector)
    open(joinpath(case_dir, "data", "tasks.jsonc"), "w") do io
        JSON.print(io, Dict("tasks" => tasks))
    end
end

"""
    __setup_1dtoy_case(; tasks, branchings = 3)

Copy `example/1dtoy` into a fresh temporary directory, replacing its tasks
and reducing the number of branchings so the case trains in a few seconds.
Returns the path of the copy; nothing is ever written inside `example/`.
"""
function __setup_1dtoy_case(; tasks::Vector, branchings::Int = 3)::String
    case_dir = joinpath(mktempdir(), "1dtoy")
    cp(example_dir, case_dir)
    rm(joinpath(case_dir, "out"); force = true, recursive = true)

    scenarios_path = joinpath(case_dir, "data", "scenarios.jsonc")
    scenarios = SDDPlab.Utils.read_jsonc(scenarios_path, CompositeException())
    scenarios["branchings"] = branchings
    open(scenarios_path, "w") do io
        JSON.print(io, scenarios)
    end

    __write_1dtoy_tasks(case_dir, tasks)
    return case_dir
end

"""
    __with_case_dir(f, case_dir)

Run `f()` with the working directory set to `case_dir`, which is where the
lab expects to resolve relative input/output paths.
"""
function __with_case_dir(f::Function, case_dir::String)
    original = pwd()
    cd(case_dir)
    try
        return f()
    finally
        cd(original)
    end
end
