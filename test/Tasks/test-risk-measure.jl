import SDDPlab: Tasks

using Dates

EXPECTATION_DICT = convert(Dict{String,Any}, Dict())
WORSTCASE_DICT = convert(Dict{String,Any}, Dict())
AVAR_DICT = convert(Dict{String,Any}, Dict("alpha" => 0.5))
CVAR_DICT = convert(Dict{String,Any}, Dict("alpha" => 0.2, "lambda" => 0.5))

@testset "tasks-risk-measure" begin
    @testset "expectation-valid" begin
        d, e = __renew(EXPECTATION_DICT)
        @test typeof(Tasks.Expectation(d, e)) === Tasks.Expectation
    end

    @testset "worstcase-valid" begin
        d, e = __renew(WORSTCASE_DICT)
        @test typeof(Tasks.WorstCase(d, e)) === Tasks.WorstCase
    end

    @testset "avar-valid" begin
        d, e = __renew(AVAR_DICT)
        r = Tasks.AVaR(d, e)
        @test typeof(r) === Tasks.AVaR
        @test length(e) == 0
        @test r.alpha == 0.5
    end

    @testset "avar-invalid-alpha" begin
        d, e = __renew(AVAR_DICT)
        d = __modif_key(d, "alpha", -0.1)
        @test Tasks.AVaR(d, e) === nothing
        @test __has_error(e, "alpha (-0.1) must be in [0, 1]")
    end

    @testset "cvar-valid" begin
        d, e = __renew(CVAR_DICT)
        r = Tasks.CVaR(d, e)
        @test typeof(r) === Tasks.CVaR
        @test length(e) == 0
        @test (r.alpha, r.lambda) == (0.2, 0.5)
    end

    @testset "cvar-invalid-alpha" begin
        d, e = __renew(CVAR_DICT)
        d = __modif_key(d, "alpha", -0.1)
        @test Tasks.CVaR(d, e) === nothing
        @test __has_error(e, "alpha (-0.1) must be in [0, 1]")
    end

    @testset "cvar-invalid-lambda" begin
        d, e = __renew(CVAR_DICT)
        d = __modif_key(d, "lambda", 1.1)
        @test Tasks.CVaR(d, e) === nothing
        @test __has_error(e, "lambda (1.1) must be in [0, 1]")
    end
end