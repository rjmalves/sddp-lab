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

CFG_DICT = Dict{String,Any}(
    "buses" => Dict{String,Any}("entities" => BUSES_DICT),
    "lines" => Dict{String,Any}("entities" => [LINE_DICT]),
    "hydros" => Dict{String,Any}("entities" => [HYDRO_DICT]),
    "thermals" => Dict{String,Any}("entities" => [THERMAL_DICT]),
)

@testset "system-systemdata" begin
    @testset "system-valid" begin
        @test System.SystemData(deepcopy(CFG_DICT)) isa System.SystemData
    end

    @testset "system-invalid" begin
        d = deepcopy(CFG_DICT)
        delete!(d, "thermals")
        @test_throws r"system - key 'thermals' not found" System.SystemData(d)
    end

    @testset "system-valid-from-file" begin
        cd(example_data_dir) do
            @test System.SystemData("system.jsonc") isa System.SystemData
        end
    end

    @testset "system-hydro-bus-not-found" begin
        d = deepcopy(CFG_DICT)
        d["hydros"]["entities"][1]["bus_id"] = 3
        @test_throws r"Hydro 1 - bus_id \(3\) not found in buses" System.SystemData(d)
    end

    @testset "system-thermal-bus-not-found" begin
        d = deepcopy(CFG_DICT)
        d["thermals"]["entities"][1]["bus_id"] = 3
        @test_throws r"Thermal 1 - bus_id \(3\) not found in buses" System.SystemData(d)
    end

    @testset "system-line-source-bus-not-found" begin
        d = deepcopy(CFG_DICT)
        d["lines"]["entities"][1]["source_bus_id"] = 3
        @test_throws r"Line 1 - bus_id \(3\) not found in buses" System.SystemData(d)
    end

    @testset "system-line-target-bus-not-found" begin
        d = deepcopy(CFG_DICT)
        d["lines"]["entities"][1]["target_bus_id"] = 3
        @test_throws r"Line 1 - bus_id \(3\) not found in buses" System.SystemData(d)
    end

    @testset "system-duplicate-bus-id" begin
        d = deepcopy(CFG_DICT)
        push!(d["buses"]["entities"], deepcopy(BUSES_DICT[1]))
        @test_throws r"Bus ids must be unique" System.SystemData(d)
    end
end
