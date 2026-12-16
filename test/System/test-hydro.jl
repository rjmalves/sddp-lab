import SDDPlab: System

DICT = Dict(
    "id" => 1,
    "name" => "UHE1",
    "downstream_id" => 0,
    "bus_id" => 1,
    "productivity" => 1.0,
    "initial_storage" => 50.0,
    "min_storage" => 0.0,
    "max_storage" => 100.0,
    "min_generation" => 0.0,
    "max_generation" => 300.0,
    "spillage_penalty" => 0.01,
)

BUSES_DICT = Dict{String,Any}(
    "entities" => [
        Dict("id" => 1, "name" => "SE", "deficit_cost" => 1000.0),
        Dict("id" => 2, "name" => "NE", "deficit_cost" => 1000.0),
    ],
)

BUSES = System.Buses(BUSES_DICT, CompositeException())

@testset "system-hydro" begin
    @testset "hydro-valid" begin
        d, e = __renew(DICT)
        h = System.Hydro(d, BUSES, e)
        @test typeof(h) === System.Hydro
        @test length(e) == 0
        @test (h.bus_id, h.initial_storage, h.max_storage) == (1, 50.0, 100.0)
    end

    @testset "hydro-invalid-id" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "id", 0)
        @test System.Hydro(d, BUSES, e) === nothing
        @test __has_error(e, "Hydro id (0) must be positive")
    end

    @testset "hydro-invalid-bus-id" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "bus_id", 3)
        @test System.Hydro(d, BUSES, e) === nothing
        @test __has_error(e, "bus_id (3) not found in buses")
    end

    @testset "hydro-invalid-downstream-id" begin
        d, e = __renew(DICT)
        d = __modif_key(d, "downstream_id", -1)
        @test System.Hydro(d, BUSES, e) === nothing
        @test __has_error(e, "downstream_id (-1) must be non-negative")
    end

    @testset "hydro-missing-name" begin
        d, e = __renew(DICT)
        d = __remove_key(d, "name")
        @test System.Hydro(d, BUSES, e) === nothing
        @test __has_error(e, "Key 'name' not found")
    end
end