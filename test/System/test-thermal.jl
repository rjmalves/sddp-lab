import SDDPlab: System

DICT = Dict(
    "id" => 1,
    "name" => "UTE1",
    "bus_id" => 1,
    "min_generation" => 0.0,
    "max_generation" => 300.0,
    "cost" => 100.0,
)

BUSES_DICT = Dict{String,Any}(
    "entities" => [
        Dict("id" => 1, "name" => "SE", "deficit_cost" => 1000.0),
        Dict("id" => 2, "name" => "NE", "deficit_cost" => 1000.0),
    ],
)

BUSES = System.Buses(BUSES_DICT, CompositeException())

@testset "system-thermal" begin
    @testset "thermal-valid" begin
        d, e = __renew(DICT)
        t = System.Thermal(d, BUSES, e)
        @test typeof(t) === System.Thermal
        @test length(e) == 0
        @test (t.bus_id, t.max_generation, t.cost) == (1, 300.0, 100.0)
    end

    @testset "thermal-invalid-id" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "id", 0)
        @test System.Thermal(d, BUSES, e) === nothing
        @test __has_error(e, "Thermal id (0) must be positive")
    end

    @testset "thermal-invalid-bus-id" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "bus_id", 3)
        @test System.Thermal(d, BUSES, e) === nothing
        @test __has_error(e, "bus_id (3) not found in buses")
    end

    @testset "thermal-missing-name" begin
        d, e = __renew(DICT)
        d = __remove_key(d, "name")
        @test System.Thermal(d, BUSES, e) === nothing
        @test __has_error(e, "Key 'name' not found")
    end
end