import SDDPlab: System

DICT = Dict{String,Any}("id" => 1, "name" => "SIN", "deficit_cost" => 1000.0)

@testset "system-bus" begin
    @testset "bus-valid" begin
        d = deepcopy(DICT)
        @test System.Bus(d) isa System.Bus
    end

    @testset "bus-invalid-id" begin
        d = deepcopy(DICT)
        d["id"] = 0
        @test_throws "Bus 0 - id (0) must be positive" System.Bus(d)
    end

    @testset "bus-missing-name" begin
        d = deepcopy(DICT)
        delete!(d, "name")
        @test_throws "Bus 1 - key 'name' not found" System.Bus(d)
    end

    # --- Schema boundary tests ---

    @testset "bus-boundary-id-zero-fails" begin
        d = deepcopy(DICT)
        d["id"] = 0
        @test_throws "Bus 0 - id (0) must be positive" System.Bus(d)
    end

    @testset "bus-boundary-id-one-passes" begin
        d = deepcopy(DICT)
        d["id"] = 1
        @test System.Bus(d) isa System.Bus
    end

    @testset "bus-boundary-id-negative-fails" begin
        d = deepcopy(DICT)
        d["id"] = -1
        @test_throws "Bus -1 - id (-1) must be positive" System.Bus(d)
    end

    @testset "bus-invalid-deficit-cost-zero" begin
        d = deepcopy(DICT)
        d["deficit_cost"] = 0.0
        @test_throws "Bus 1 - deficit_cost (0.0) must be positive" System.Bus(d)
    end

    @testset "bus-invalid-deficit-cost-negative" begin
        d = deepcopy(DICT)
        d["deficit_cost"] = -100.0
        @test_throws "Bus 1 - deficit_cost (-100.0) must be positive" System.Bus(d)
    end

    @testset "bus-invalid-name-empty" begin
        d = deepcopy(DICT)
        d["name"] = ""
        @test_throws "Bus 1 - name () must be non-empty" System.Bus(d)
    end

    @testset "bus-invalid-name-special-chars" begin
        d = deepcopy(DICT)
        d["name"] = "bus@#\$!"
        @test_throws "Bus 1 - name (bus@#\$!) must be matching ^[\\sa-zA-Z0-9_-]*\$" System.Bus(
            d
        )
    end

    @testset "bus-valid-name-with-spaces-and-hyphens" begin
        d = deepcopy(DICT)
        d["name"] = "South East-1"
        @test System.Bus(d) isa System.Bus
    end

    @testset "bus-missing-deficit-cost" begin
        d = deepcopy(DICT)
        delete!(d, "deficit_cost")
        @test_throws "Bus 1 - key 'deficit_cost' not found" System.Bus(d)
    end

    @testset "bus-missing-id" begin
        d = deepcopy(DICT)
        delete!(d, "id")
        @test_throws "Bus ? - key 'id' not found" System.Bus(d)
    end

    # --- Buses collection ---

    @testset "buses-inline" begin
        d = Dict{String,Any}(
            "entities" => [
                Dict{String,Any}("id" => 1, "name" => "SE", "deficit_cost" => 1000.0),
                Dict{String,Any}("id" => 2, "name" => "NE", "deficit_cost" => 500.0),
            ],
        )
        buses = System.Buses(d)
        @test buses isa System.Buses
        @test System.get_ids(buses) == [1, 2]
    end

    @testset "buses-inline-invalid-entity" begin
        d = Dict{String,Any}("entities" => [deepcopy(DICT), Dict{String,Any}("id" => 2)])
        @test_throws r"Bus 2 - key 'name' not found" System.Buses(d)
    end

    @testset "buses-missing-entities" begin
        @test_throws r"buses - key 'entities' not found" System.Buses(Dict{String,Any}())
    end

    @testset "buses-from-file" begin
        cd(example_data_dir) do
            d = Dict{String,Any}("file" => "buses.csv")
            buses = System.Buses(d)
            @test buses isa System.Buses
            @test System.get_ids(buses) == [1]
            @test buses.entities[1].name == "1dtoy"
            @test buses.entities[1].deficit_cost == 50.0
        end
    end

    @testset "buses-from-file-missing-file" begin
        cd(example_data_dir) do
            d = Dict{String,Any}("file" => "missing.csv")
            @test_throws r"missing\.csv not found!" System.Buses(d)
        end
    end

    @testset "buses-from-file-invalid-default-values" begin
        d = Dict{String,Any}("file" => "buses.csv", "default_values" => 1)
        @test_throws r"buses - Key 'default_values' \(1\) can't be converted" System.Buses(
            d
        )
    end

    @testset "buses-from-file-missing-default" begin
        mktempdir() do dir
            write(joinpath(dir, "buses.csv"), "id,name,deficit_cost\n1,SE,-\n")
            cd(dir) do
                d = Dict{String,Any}("file" => "buses.csv")
                @test_throws r"buses - Key 'deficit_cost' requires a default value" System.Buses(
                    d
                )
            end
        end
    end

    @testset "buses-from-file-default-filled" begin
        mktempdir() do dir
            write(joinpath(dir, "buses.csv"), "id,name,deficit_cost\n1,SE,-\n")
            cd(dir) do
                d = Dict{String,Any}(
                    "file" => "buses.csv",
                    "default_values" => Dict{String,Any}("deficit_cost" => 250.0),
                )
                buses = System.Buses(d)
                @test buses.entities[1].deficit_cost == 250.0
            end
        end
    end

    @testset "buses-check-consistency-valid" begin
        d = Dict{String,Any}(
            "entities" => [
                Dict{String,Any}("id" => 1, "name" => "SE", "deficit_cost" => 1000.0),
                Dict{String,Any}("id" => 2, "name" => "NE", "deficit_cost" => 1000.0),
            ],
        )
        @test isnothing(System.check_consistency(System.Buses(d)))
    end

    @testset "buses-check-consistency-duplicate-ids" begin
        d = Dict{String,Any}(
            "entities" => [
                Dict{String,Any}("id" => 1, "name" => "SE", "deficit_cost" => 1000.0),
                Dict{String,Any}("id" => 1, "name" => "NE", "deficit_cost" => 1000.0),
            ],
        )
        buses = System.Buses(d)
        @test_throws r"Bus ids must be unique" System.check_consistency(buses)
    end

    @testset "buses-check-consistency-duplicate-names" begin
        d = Dict{String,Any}(
            "entities" => [
                Dict{String,Any}("id" => 1, "name" => "SE", "deficit_cost" => 1000.0),
                Dict{String,Any}("id" => 2, "name" => "SE", "deficit_cost" => 1000.0),
            ],
        )
        buses = System.Buses(d)
        @test_throws r"Bus names must be unique" System.check_consistency(buses)
    end
end
