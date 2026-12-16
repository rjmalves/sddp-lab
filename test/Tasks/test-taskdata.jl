import SDDPlab: Tasks

# Task dict builders live in test/fixtures.jl

# Creating Policy Task dict
POLICY_PARAMS_DICT = _create_policy_params_dict()

# Creating Simulation Task dict
SIMULATION_POLICY_DICT = _create_simulation_policy_path_dict(
    false, "out/policy", Dict("kind" => "AnyFormat", "params" => Dict())
)
SIMULATION_PARAMS_DICT = _create_simulation_params_dict(SIMULATION_POLICY_DICT)

# Creating Tasks dict
TASKS_DICT = convert(
    Dict{String,Any},
    Dict(
        "tasks" => [
            _create_policy_dict(POLICY_PARAMS_DICT),
            _create_simulation_dict(SIMULATION_PARAMS_DICT),
        ],
    ),
)

@testset "task-taskdata" begin
    @testset "task-valid" begin
        d, e = __renew(convert(Dict{String,Any}, TASKS_DICT))
        tasks = Tasks.TasksData(d, e)
        @test typeof(tasks) === Tasks.TasksData
    end
    @testset "task-invalid" begin
        d, e = __renew(convert(Dict{String,Any}, TASKS_DICT))
        d = __modif_key(d, "tasks", Dict())
        tasks = Tasks.TasksData(d, e)
        @test tasks === nothing
    end
    @testset "task-valid-simulation-policy" begin
        d_simulation_policy = _create_simulation_policy_path_dict(
            true, "out/policy", Dict("kind" => "AnyFormat", "params" => Dict())
        )
        d_simulation = _create_simulation_dict(
            _create_simulation_params_dict(d_simulation_policy)
        )
        d_policy = _create_policy_dict(_create_policy_params_dict())
        d_tasks = Dict("tasks" => [d_policy, d_simulation])
        d, e = __renew(convert(Dict{String,Any}, d_tasks))
        tasks = Tasks.TasksData(d, e)
        @test typeof(tasks) === Tasks.TasksData
    end
    @testset "task-invalid-simulation-policy" begin
        d_simulation_policy = _create_simulation_policy_path_dict(
            false, "policy", Dict("kind" => "AnyFormat", "params" => Dict())
        )
        d_simulation = _create_simulation_dict(
            _create_simulation_params_dict(d_simulation_policy)
        )
        d_tasks = Dict("tasks" => [d_simulation])
        d, e = __renew(convert(Dict{String,Any}, d_tasks))
        tasks = Tasks.TasksData(d, e)
        @test tasks === nothing
    end
end
