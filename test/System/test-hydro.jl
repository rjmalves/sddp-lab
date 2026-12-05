import SDDPlab: System

using Graphs

DICT = Dict{String,Any}(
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

@testset "system-hydro" begin
    @testset "hydro-valid" begin
        d = deepcopy(DICT)
        @test System.Hydro(d) isa System.Hydro
    end

    @testset "hydro-nonexistent-name" begin
        d = deepcopy(DICT)
        delete!(d, "name")
        @test_throws r"Hydro 1 - key 'name' not found" System.Hydro(d)
    end

    @testset "hydro-missing-id" begin
        d = deepcopy(DICT)
        delete!(d, "id")
        @test_throws r"Hydro \? - key 'id' not found" System.Hydro(d)
    end

    # --- Schema boundary tests ---

    @testset "hydro-boundary-id-zero-fails" begin
        d = deepcopy(DICT)
        d["id"] = 0
        @test_throws r"Hydro 0 - id \(0\) must be positive" System.Hydro(d)
    end

    @testset "hydro-boundary-id-one-passes" begin
        d = deepcopy(DICT)
        d["id"] = 1
        @test System.Hydro(d) isa System.Hydro
    end

    @testset "hydro-invalid-negative-productivity" begin
        d = deepcopy(DICT)
        d["productivity"] = -1.0
        @test_throws r"Hydro 1 - productivity \(-1\.0\) must be non-negative" System.Hydro(
            d
        )
    end

    @testset "hydro-invalid-negative-downstream-id" begin
        d = deepcopy(DICT)
        d["downstream_id"] = -1
        @test_throws r"Hydro 1 - downstream_id \(-1\) must be non-negative" System.Hydro(d)
    end

    @testset "hydro-invalid-bus-id-type" begin
        d = deepcopy(DICT)
        d["bus_id"] = "one"
        @test_throws r"Hydro 1 - .*bus_id" System.Hydro(d)
    end

    # --- Cross-field checks ---

    @testset "hydro-invalid-initial-storage-out-of-bounds" begin
        d = deepcopy(DICT)
        d["initial_storage"] = 150.0
        @test_throws r"Hydro 1 - initial_storage \(150\.0\) not in \[0\.0, 100\.0\]" System.Hydro(
            d
        )
    end

    @testset "hydro-invalid-min-greater-than-max-storage" begin
        d = deepcopy(DICT)
        d["min_storage"] = 200.0
        d["max_storage"] = 50.0
        @test_throws r"Hydro 1 - max_storage \(50\.0\) must be >= min_storage \(200\.0\)" System.Hydro(
            d
        )
    end

    @testset "hydro-invalid-min-greater-than-max-generation" begin
        d = deepcopy(DICT)
        d["min_generation"] = 500.0
        d["max_generation"] = 100.0
        @test_throws r"Hydro 1 - max_generation \(100\.0\) must be >= min_generation \(500\.0\)" System.Hydro(
            d
        )
    end

    @testset "hydro-storage-bounds-checked-before-generation" begin
        d = deepcopy(DICT)
        d["min_storage"] = 200.0
        d["max_storage"] = 50.0
        d["min_generation"] = 500.0
        d["max_generation"] = 100.0
        @test_throws r"Hydro 1 - max_storage .* must be >= min_storage" System.Hydro(d)
    end

    # --- Hydros collection ---

    @testset "hydros-inline" begin
        d = Dict{String,Any}(
            "entities" => [
                deepcopy(DICT),
                merge(
                    deepcopy(DICT),
                    Dict{String,Any}("id" => 2, "name" => "UHE2", "downstream_id" => 1),
                ),
            ],
        )
        hydros = System.Hydros(d)
        @test hydros isa System.Hydros
        @test System.get_ids(hydros) == [1, 2]
        @test ne(hydros.topology) == 1
        @test has_edge(hydros.topology, 2, 1)
        @test !haskey(d, "topology")
        @test eltype(d["entities"]) == Dict{String,Any}
    end

    @testset "hydros-inline-invalid-entity" begin
        invalid = merge(deepcopy(DICT), Dict{String,Any}("id" => 2))
        delete!(invalid, "name")
        d = Dict{String,Any}("entities" => [deepcopy(DICT), invalid])
        @test_throws r"Hydro 2 - key 'name' not found" System.Hydros(d)
    end

    @testset "hydros-missing-entities" begin
        @test_throws r"hydros - key 'entities' not found" System.Hydros(Dict{String,Any}())
    end

    @testset "hydros-from-file" begin
        cd(example_data_dir) do
            d = Dict{String,Any}(
                "file" => "hydros.csv",
                "default_values" => Dict{String,Any}("downstream_id" => 0),
            )
            hydros = System.Hydros(d)
            @test hydros isa System.Hydros
            @test System.get_ids(hydros) == [1]
            @test hydros.entities[1].name == "UHE1"
            @test hydros.entities[1].downstream_id == 0
            @test ne(hydros.topology) == 0
        end
    end

    @testset "hydros-from-file-missing-default" begin
        cd(example_data_dir) do
            d = Dict{String,Any}("file" => "hydros.csv")
            @test_throws r"hydros - .*downstream_id" System.Hydros(d)
        end
    end

    @testset "hydros-from-file-missing-file" begin
        cd(example_data_dir) do
            d = Dict{String,Any}("file" => "missing.csv")
            @test_throws r"missing\.csv not found!" System.Hydros(d)
        end
    end

    # --- check_consistency ---

    @testset "hydros-check-consistency-valid" begin
        d = Dict{String,Any}(
            "entities" => [
                deepcopy(DICT),
                merge(
                    deepcopy(DICT),
                    Dict{String,Any}("id" => 2, "name" => "UHE2", "downstream_id" => 1),
                ),
            ],
        )
        @test isnothing(System.check_consistency(System.Hydros(d)))
    end

    @testset "hydros-check-consistency-duplicate-ids" begin
        d = Dict{String,Any}(
            "entities" =>
                [deepcopy(DICT), merge(deepcopy(DICT), Dict{String,Any}("name" => "UHE2"))],
        )
        hydros = System.Hydros(d)
        @test_throws r"Hydro ids must be unique" System.check_consistency(hydros)
    end

    @testset "hydros-check-consistency-duplicate-names" begin
        d = Dict{String,Any}(
            "entities" =>
                [deepcopy(DICT), merge(deepcopy(DICT), Dict{String,Any}("id" => 2))],
        )
        hydros = System.Hydros(d)
        @test_throws r"Hydro names must be unique" System.check_consistency(hydros)
    end

    @testset "hydros-check-consistency-cycle" begin
        d = Dict{String,Any}(
            "entities" => [
                merge(deepcopy(DICT), Dict{String,Any}("downstream_id" => 2)),
                merge(
                    deepcopy(DICT),
                    Dict{String,Any}("id" => 2, "name" => "UHE2", "downstream_id" => 1),
                ),
            ],
        )
        hydros = System.Hydros(d)
        @test_throws r"Hydro topology must be a DAG" System.check_consistency(hydros)
    end
end
