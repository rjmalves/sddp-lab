import SDDPlab: System

DICT = Dict(
    "id" => 1,
    "name" => "SIN",
    "source_bus_id" => 1,
    "target_bus_id" => 2,
    "capacity" => 500.0,
    "exchange_penalty" => 0.0,
)

BUSES_DICT = Dict{String,Any}(
    "entities" => [
        Dict("id" => 1, "name" => "SE", "deficit_cost" => 1000.0),
        Dict("id" => 2, "name" => "NE", "deficit_cost" => 1000.0),
    ],
)

BUSES = System.Buses(BUSES_DICT, CompositeException())

@testset "system-line" begin
    @testset "line-valid" begin
        d, e = __renew(DICT)
        l = System.Line(d, BUSES, e)
        @test typeof(l) === System.Line
        @test length(e) == 0
        @test (l.source_bus_id, l.target_bus_id, l.capacity) == (1, 2, 500.0)
    end

    @testset "line-invalid-id" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "id", 0)
        @test System.Line(d, BUSES, e) === nothing
        @test __has_error(e, "Line id (0) must be positive")
    end

    @testset "line-invalid-bus-id" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "target_bus_id", 3)
        @test System.Line(d, BUSES, e) === nothing
        @test __has_error(e, "bus_id (3) not found in buses")
    end

    @testset "line-missing-name" begin
        d, e = __renew(DICT)
        d = __remove_key(d, "name")
        @test System.Line(d, BUSES, e) === nothing
        @test __has_error(e, "Key 'name' not found")
    end
end