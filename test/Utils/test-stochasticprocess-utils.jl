import SDDPlab: Utils

# Seasons are 1-based and cyclic: after season `period` comes season 1 again.
# Both helpers must agree with Julia's `mod1` for every input, which is checked
# over a wide range besides the hand-picked cases of each branch.

@testset "stochasticprocess-utils" begin
    @testset "node2season" begin
        init_1 = [Utils.__node2season(i, 4, 1) for i in 1:8]
        @test init_1 == [1, 2, 3, 4, 1, 2, 3, 4]

        init_2 = [Utils.__node2season(i, 4, 2) for i in 1:8]
        @test init_2 == [2, 3, 4, 1, 2, 3, 4, 1]

        # starting at the last season wraps on the very next node
        init_4 = [Utils.__node2season(i, 4, 4) for i in 1:5]
        @test init_4 == [4, 1, 2, 3, 4]

        # monthly case, more than two full years ahead
        @test Utils.__node2season(25, 12, 1) == 1
        @test Utils.__node2season(36, 12, 1) == 12
        @test Utils.__node2season(30, 12, 6) == 11
    end

    @testset "node2season-matches-mod1" begin
        @test all(
            Utils.__node2season(node, period, initial) ==
            mod1(initial + node - 1, period) for period in [4, 12] for
            initial in 1:period for node in 1:(5 * period)
        )
    end

    @testset "lagged_season" begin
        # lag within the same cycle (m >= 1)
        @test Utils.__lagged_season(5, 2, 12) == 3
        @test Utils.__lagged_season(3, 2, 12) == 1
        # lag that goes back to the previous cycle (-period < m < 1)
        @test Utils.__lagged_season(1, 1, 12) == 12
        @test Utils.__lagged_season(2, 4, 12) == 10
        @test Utils.__lagged_season(1, 12, 12) == 1
        # lag longer than a whole cycle (m <= -period)
        @test Utils.__lagged_season(1, 13, 12) == 12
        @test Utils.__lagged_season(2, 26, 12) == 12
        @test Utils.__lagged_season(4, 8, 4) == 4
    end

    @testset "lagged_season-matches-mod1" begin
        @test all(
            Utils.__lagged_season(season, lag, period) == mod1(season - lag, period)
            for period in [4, 12] for season in 1:period for lag in 1:(3 * period)
        )
    end
end
