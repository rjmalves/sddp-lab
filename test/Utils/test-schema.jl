import SDDPlab: Utils

@testset "schema" begin
    @testset "predicate-factories" begin
        @testset "positive" begin
            c = Utils.positive()
            @test c.predicate(1) == true
            @test c.predicate(0) == false
            @test c.predicate(-1) == false
        end

        @testset "non_negative" begin
            c = Utils.non_negative()
            @test c.predicate(0) == true
            @test c.predicate(1) == true
            @test c.predicate(-1) == false
        end

        @testset "in_range" begin
            c = Utils.in_range(0, 1)
            @test c.predicate(0) == true
            @test c.predicate(0.5) == true
            @test c.predicate(1) == true
            @test c.predicate(-0.1) == false
            @test c.predicate(1.1) == false
        end

        @testset "in_range_exclusive" begin
            c = Utils.in_range_exclusive(0, 1)
            @test c.predicate(0) == false
            @test c.predicate(0.5) == true
            @test c.predicate(1) == false
        end

        @testset "non_empty" begin
            c = Utils.non_empty()
            @test c.predicate("abc") == true
            @test c.predicate("") == false
        end

        @testset "matches" begin
            c = Utils.matches(r"^[a-z]+$")
            @test c.predicate("abc") == true
            @test c.predicate("ABC") == false
            @test c.predicate("") == false
        end
    end
end
