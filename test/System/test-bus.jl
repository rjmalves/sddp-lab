import SDDPlab: System

DICT = Dict("id" => 1, "name" => "SIN", "deficit_cost" => 1000.0)

@testset "system-bus" begin
    @testset "bus-valid" begin
        d, e = __renew(DICT)
        b = System.Bus(d, e)
        @test typeof(b) === System.Bus
        @test length(e) == 0
        @test (b.id, b.name, b.deficit_cost) == (1, "SIN", 1000.0)
    end

    @testset "bus-invalid-id" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "id", 0)
        @test System.Bus(d, e) === nothing
        @test __has_error(e, "Bus id (0) must be positive")
    end

    @testset "bus-missing-name" begin
        d, e = __renew(DICT)
        d = __remove_key(d, "name")
        @test System.Bus(d, e) === nothing
        @test __has_error(e, "Key 'name' not found")
    end
end