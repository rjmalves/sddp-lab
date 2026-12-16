import SDDPlab: Tasks

using Dates

DICT = Dict{String,Any}(
    "min_iterations" => 10,
    "max_iterations" => 100,
    "stopping_criteria" => Dict(
        "kind" => "LowerBoundStability",
        "params" => Dict("threshold" => 0.05, "num_iterations" => 5),
    ),
)

@testset "tasks-convergence" begin
    @testset "convergence-valid" begin
        d, e = __renew(DICT)
        c = Tasks.Convergence(d, e)
        @test typeof(c) === Tasks.Convergence
        @test length(e) == 0
        @test (c.min_iterations, c.max_iterations) == (10, 100)
        @test c.stopping_criteria isa Tasks.LowerBoundStability
    end

    @testset "convergence-invalid-min_iterations" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "min_iterations", -10)
        @test Tasks.Convergence(d, e) === nothing
        @test __has_error(e, "min_iterations (-10) must be positive")
    end

    @testset "convergence-invalid-max_iterations" begin
        # only max_iterations is changed, so the failure can only come from it
        d, e = __renew(DICT)
        d = __modif_key(d, "max_iterations", -5)
        @test Tasks.Convergence(d, e) === nothing
        @test __has_error(e, "max_iterations (-5) must be positive")
    end

    @testset "convergence-invalid-iterations" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "max_iterations", 1)
        @test Tasks.Convergence(d, e) === nothing
        @test __has_error(e, "max_iterations (1) must be >= min_iterations (10)")
    end

    @testset "convergence-invalid-stopping_criteria" begin
        d, e = __renew(DICT)
        d = __modif_key(
            d,
            "stopping_criteria",
            Dict(
                "kind" => "LowerBoundStability",
                "params" => Dict("threshold" => -0.05, "num_iterations" => 5),
            ),
        )
        @test Tasks.Convergence(d, e) === nothing
        @test __has_error(e, "threshold (-0.05) must be positive")
    end
end