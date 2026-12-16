import SDDPlab: Tasks

# Task dict builders live in test/fixtures.jl

ECHO_PARAMS = _create_echo_dict()["params"]
POLICY_PARAMS = _create_policy_params_dict()
SIMULATION_PARAMS = _create_simulation_params_dict(
    _create_simulation_policy_path_dict(true, ".", __kind_params("AnyFormat"))
)

@testset "tasks-taskdefinition" begin
    @testset "taskdefinition-echo-valid" begin
        d, e = __renew(ECHO_PARAMS)
        t = Tasks.Echo(d, e)
        @test typeof(t) === Tasks.Echo
        @test length(e) == 0
        @test t.results.path == "out/echo"
    end

    @testset "taskdefinition-echo-missing-results" begin
        d, e = __renew(ECHO_PARAMS)
        d = __remove_key(d, "results")
        @test Tasks.Echo(d, e) === nothing
        @test __has_error(e, "Key 'results' not found")
    end

    @testset "taskdefinition-policy-valid" begin
        d, e = __renew(POLICY_PARAMS)
        t = Tasks.Policy(d, e)
        @test typeof(t) === Tasks.Policy
        @test length(e) == 0
        @test t.convergence.max_iterations == 100
        @test t.risk_measure isa Tasks.Expectation
    end

    @testset "taskdefinition-policy-missing-convergence" begin
        d, e = __renew(POLICY_PARAMS)
        d = __remove_key(d, "convergence")
        @test Tasks.Policy(d, e) === nothing
        @test __has_error(e, "Key 'convergence' not found")
    end

    @testset "taskdefinition-simulation-valid" begin
        d, e = __renew(SIMULATION_PARAMS)
        t = Tasks.Simulation(d, e)
        @test typeof(t) === Tasks.Simulation
        @test length(e) == 0
        @test t.num_simulated_series == 500
        @test t.policy.load == true
    end

    @testset "taskdefinition-simulation-missing-policy" begin
        d, e = __renew(SIMULATION_PARAMS)
        d = __remove_key(d, "policy")
        @test Tasks.Simulation(d, e) === nothing
        @test __has_error(e, "Key 'policy' not found")
    end

    @testset "taskdefinition-simulation-invalid-policy-type" begin
        d, e = __renew(SIMULATION_PARAMS)
        d = __modif_key(d, "policy", "out/policy")
        @test Tasks.Simulation(d, e) === nothing
        @test __has_error(e, "Key 'policy'")
    end
end
