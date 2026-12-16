import SDDPlab: System

BUSES_DICT = [
    Dict("id" => 1, "name" => "SE", "deficit_cost" => 1000.0),
    Dict("id" => 2, "name" => "NE", "deficit_cost" => 1000.0),
]

LINE_DICT = Dict(
    "id" => 1,
    "name" => "SIN",
    "source_bus_id" => 1,
    "target_bus_id" => 2,
    "capacity" => 500.0,
    "exchange_penalty" => 0.0,
)

HYDRO_DICT = Dict(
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

THERMAL_DICT = Dict(
    "id" => 1,
    "name" => "UTE1",
    "bus_id" => 1,
    "min_generation" => 0.0,
    "max_generation" => 300.0,
    "cost" => 100.0,
)

CFG_DICT = Dict(
    "buses" => Dict{String,Any}("entities" => BUSES_DICT),
    "lines" => Dict{String,Any}("entities" => [LINE_DICT]),
    "hydros" => Dict{String,Any}("entities" => [HYDRO_DICT]),
    "thermals" => Dict{String,Any}("entities" => [THERMAL_DICT]),
)

@testset "system-systemdata" begin
    @testset "system-valid" begin
        d, e = __renew(convert(Dict{String,Any}, CFG_DICT))
        system = System.SystemData(d, e)
        @test typeof(system) === System.SystemData
        @test length(e) == 0
        @test length(System.get_buses_entities(system)) == 2
        @test length(System.get_lines_entities(system)) == 1
        @test length(System.get_hydros_entities(system)) == 1
        @test length(System.get_thermals_entities(system)) == 1
    end

    @testset "system-invalid-buses" begin
        d, e = __renew(convert(Dict{String,Any}, CFG_DICT))
        d = __modif_key(d, "buses", [HYDRO_DICT])
        @test System.SystemData(d, e) === nothing
        @test length(e) > 0
    end

    @testset "system-missing-thermals" begin
        d, e = __renew(convert(Dict{String,Any}, CFG_DICT))
        d = __remove_key(d, "thermals")
        @test System.SystemData(d, e) === nothing
        @test __has_error(e, "Key 'thermals' not found")
    end

    @testset "system-valid-from-file" begin
        e = CompositeException()
        s = __with_case_dir(example_data_dir) do
            System.SystemData("system.jsonc", e)
        end
        @test typeof(s) === System.SystemData
        @test length(e) == 0
        # 1dtoy: 1 bus, no lines, 1 hydro (UHE1), 2 thermals (UTE1, UTE2)
        @test length(System.get_buses_entities(s)) == 1
        @test length(System.get_lines_entities(s)) == 0
        @test [h.name for h in System.get_hydros_entities(s)] == ["UHE1"]
        @test [t.cost for t in System.get_thermals_entities(s)] == [5.0, 10.0]
        # default_values from system.jsonc fill what hydros.csv leaves blank
        @test System.get_hydros_entities(s)[1].downstream_id == 0
    end
end