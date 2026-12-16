import SDDPlab: Algorithm

using Dates

DICT = Dict(
    "index" => 1, "start_date" => DateTime(2024, 1, 1), "end_date" => DateTime(2024, 2, 1)
)

@testset "algorithm-stage" begin
    @testset "stage-valid" begin
        d, e = __renew(DICT)
        s = Algorithm.Stage(d, e)
        @test typeof(s) === Algorithm.Stage
        @test length(e) == 0
        @test s.index == 1
        @test s.end_date == DateTime(2024, 2, 1)
    end

    @testset "stage-invalid-index" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "index", 0)
        @test Algorithm.Stage(d, e) === nothing
        @test __has_error(e, "Stage index (0) must be positive")
    end

    @testset "stage-invalid-dates" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "end_date", DateTime(2024, 1, 1))
        @test Algorithm.Stage(d, e) === nothing
        @test __has_error(e, "must be < end_date")
    end
end