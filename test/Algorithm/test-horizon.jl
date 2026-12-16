import SDDPlab: Algorithm

using Dates

DICT = convert(
    Dict{String,Any},
    Dict(
        "stages" => [
            Dict(
                "index" => 1,
                "start_date" => DateTime(2024, 1, 1),
                "end_date" => DateTime(2024, 2, 1),
            ),
            Dict(
                "index" => 2,
                "start_date" => DateTime(2024, 2, 1),
                "end_date" => DateTime(2024, 3, 1),
            ),
        ],
    ),
)

@testset "algorithm-horizon" begin
    @testset "explicit-horizon-valid" begin
        d, e = __renew(DICT)
        h = Algorithm.ExplicitHorizon(d, e)
        @test typeof(h) === Algorithm.ExplicitHorizon
        @test length(e) == 0
        @test [s.index for s in h.stages] == [1, 2]
    end

    @testset "explicit-horizon-invalid-indexes" begin
        d, e = __renew(DICT)
        d = __modif_key(
            d,
            "stages",
            [
                Dict(
                    "index" => 1,
                    "start_date" => DateTime(2024, 1, 1),
                    "end_date" => DateTime(2024, 2, 1),
                ),
                Dict(
                    "index" => 1,
                    "start_date" => DateTime(2024, 2, 1),
                    "end_date" => DateTime(2024, 3, 1),
                ),
            ],
        )
        @test Algorithm.ExplicitHorizon(d, e) === nothing
        @test __has_error(e, "stage index (1) must be equal to 1 + 1")
    end

    @testset "explicit-horizon-invalid-dates" begin
        d, e = __renew(DICT)
        d = __modif_key(
            d,
            "stages",
            [
                Dict(
                    "index" => 1,
                    "start_date" => DateTime(2024, 1, 1),
                    "end_date" => DateTime(2024, 3, 1),
                ),
                Dict(
                    "index" => 2,
                    "start_date" => DateTime(2024, 2, 1),
                    "end_date" => DateTime(2024, 4, 1),
                ),
            ],
        )
        @test Algorithm.ExplicitHorizon(d, e) === nothing
        @test __has_error(e, "stage start date")
    end
end