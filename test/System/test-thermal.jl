import SDDPlab: System

DICT = Dict{String,Any}(
    "id" => 1,
    "name" => "UTE1",
    "bus_id" => 1,
    "min_generation" => 0.0,
    "max_generation" => 300.0,
    "cost" => 100.0,
)

@testset "system-thermal" begin
    @testset "thermal-valid" begin
        d = deepcopy(DICT)
        @test System.Thermal(d) isa System.Thermal
    end

    @testset "thermal-nonexistent-name" begin
        d = deepcopy(DICT)
        delete!(d, "name")
        @test_throws r"Thermal 1 - key 'name' not found" System.Thermal(d)
    end

    @testset "thermal-missing-id" begin
        d = deepcopy(DICT)
        delete!(d, "id")
        @test_throws r"Thermal \? - key 'id' not found" System.Thermal(d)
    end

    # --- Schema boundary tests ---

    @testset "thermal-boundary-id-zero-fails" begin
        d = deepcopy(DICT)
        d["id"] = 0
        @test_throws r"Thermal 0 - id \(0\) must be positive" System.Thermal(d)
    end

    @testset "thermal-boundary-id-one-passes" begin
        d = deepcopy(DICT)
        d["id"] = 1
        @test System.Thermal(d) isa System.Thermal
    end

    @testset "thermal-invalid-negative-cost" begin
        d = deepcopy(DICT)
        d["cost"] = -1.0
        @test_throws r"Thermal 1 - cost \(-1\.0\) must be non-negative" System.Thermal(d)
    end

    @testset "thermal-invalid-bus-id-type" begin
        d = deepcopy(DICT)
        d["bus_id"] = "one"
        @test_throws r"Thermal 1 - .*bus_id" System.Thermal(d)
    end

    # --- Cross-field checks ---

    @testset "thermal-invalid-min-greater-than-max-generation" begin
        d = deepcopy(DICT)
        d["min_generation"] = 500.0
        d["max_generation"] = 100.0
        @test_throws r"Thermal 1 - max_generation \(100\.0\) must be >= min_generation \(500\.0\)" System.Thermal(
            d
        )
    end

    @testset "thermal-zero-generation-valid" begin
        d = deepcopy(DICT)
        d["min_generation"] = 0.0
        d["max_generation"] = 0.0
        @test System.Thermal(d) isa System.Thermal
    end

    # --- Thermals collection ---

    @testset "thermals-inline" begin
        d = Dict{String,Any}(
            "entities" => [
                deepcopy(DICT),
                merge(deepcopy(DICT), Dict{String,Any}("id" => 2, "name" => "UTE2")),
            ],
        )
        thermals = System.Thermals(d)
        @test thermals isa System.Thermals
        @test System.get_ids(thermals) == [1, 2]
    end

    @testset "thermals-inline-invalid-entity" begin
        invalid = merge(deepcopy(DICT), Dict{String,Any}("id" => 2))
        delete!(invalid, "name")
        d = Dict{String,Any}("entities" => [deepcopy(DICT), invalid])
        @test_throws r"Thermal 2 - key 'name' not found" System.Thermals(d)
    end

    @testset "thermals-missing-entities" begin
        @test_throws r"thermals - key 'entities' not found" System.Thermals(
            Dict{String,Any}()
        )
    end

    @testset "thermals-from-file" begin
        cd(example_data_dir) do
            d = Dict{String,Any}("file" => "thermals.csv")
            thermals = System.Thermals(d)
            @test thermals isa System.Thermals
            @test System.get_ids(thermals) == [1, 2]
            @test [t.name for t in thermals.entities] == ["UTE1", "UTE2"]
            @test [t.cost for t in thermals.entities] == [5.0, 10.0]
        end
    end

    @testset "thermals-from-file-missing-file" begin
        cd(example_data_dir) do
            d = Dict{String,Any}("file" => "missing.csv")
            @test_throws r"missing\.csv not found!" System.Thermals(d)
        end
    end

    # --- check_consistency ---

    @testset "thermals-check-consistency-valid" begin
        d = Dict{String,Any}(
            "entities" => [
                deepcopy(DICT),
                merge(deepcopy(DICT), Dict{String,Any}("id" => 2, "name" => "UTE2")),
            ],
        )
        @test isnothing(System.check_consistency(System.Thermals(d)))
    end

    @testset "thermals-check-consistency-duplicate-ids" begin
        d = Dict{String,Any}(
            "entities" =>
                [deepcopy(DICT), merge(deepcopy(DICT), Dict{String,Any}("name" => "UTE2"))],
        )
        thermals = System.Thermals(d)
        @test_throws r"Thermal ids must be unique" System.check_consistency(thermals)
    end

    @testset "thermals-check-consistency-duplicate-names" begin
        d = Dict{String,Any}(
            "entities" =>
                [deepcopy(DICT), merge(deepcopy(DICT), Dict{String,Any}("id" => 2))],
        )
        thermals = System.Thermals(d)
        @test_throws r"Thermal names must be unique" System.check_consistency(thermals)
    end
end
