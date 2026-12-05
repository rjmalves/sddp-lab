import SDDPlab: System

DICT = Dict{String,Any}(
    "id" => 1,
    "name" => "SIN",
    "source_bus_id" => 1,
    "target_bus_id" => 2,
    "capacity" => 500.0,
    "exchange_penalty" => 0.0,
)

@testset "system-line" begin
    @testset "line-valid" begin
        d = deepcopy(DICT)
        @test System.Line(d) isa System.Line
    end

    @testset "line-invalid-id" begin
        d = deepcopy(DICT)
        d["id"] = 0
        @test_throws r"Line 0 - id \(0\) must be positive" System.Line(d)
    end

    @testset "line-nonexistent-name" begin
        d = deepcopy(DICT)
        delete!(d, "name")
        @test_throws r"Line 1 - key 'name' not found" System.Line(d)
    end

    # --- Schema boundary tests ---

    @testset "line-boundary-id-one-passes" begin
        d = deepcopy(DICT)
        d["id"] = 1
        @test System.Line(d) isa System.Line
    end

    @testset "line-boundary-id-negative-fails" begin
        d = deepcopy(DICT)
        d["id"] = -1
        @test_throws r"Line -1 - id \(-1\) must be positive" System.Line(d)
    end

    @testset "line-invalid-capacity-negative" begin
        d = deepcopy(DICT)
        d["capacity"] = -1.0
        @test_throws r"Line 1 - capacity \(-1\.0\) must be positive" System.Line(d)
    end

    @testset "line-invalid-name-special-chars" begin
        d = deepcopy(DICT)
        d["name"] = "line@#\$!"
        @test_throws r"Line 1 - name \(line@#\$!\) must be matching" System.Line(d)
    end

    @testset "line-invalid-source-bus-id-type" begin
        d = deepcopy(DICT)
        d["source_bus_id"] = "one"
        @test_throws r"Line 1 - .*source_bus_id" System.Line(d)
    end

    @testset "line-missing-capacity" begin
        d = deepcopy(DICT)
        delete!(d, "capacity")
        @test_throws r"Line 1 - key 'capacity' not found" System.Line(d)
    end

    @testset "line-missing-id" begin
        d = deepcopy(DICT)
        delete!(d, "id")
        @test_throws r"Line \? - key 'id' not found" System.Line(d)
    end

    # --- Lines collection ---

    @testset "lines-inline" begin
        d = Dict{String,Any}(
            "entities" => [
                deepcopy(DICT),
                Dict{String,Any}(
                    "id" => 2,
                    "name" => "NE-SE",
                    "source_bus_id" => 2,
                    "target_bus_id" => 1,
                    "capacity" => 300.0,
                    "exchange_penalty" => 0.5,
                ),
            ],
        )
        lines = System.Lines(d)
        @test lines isa System.Lines
        @test System.get_ids(lines) == [1, 2]
    end

    @testset "lines-inline-invalid-entity" begin
        d = Dict{String,Any}("entities" => [deepcopy(DICT), Dict{String,Any}("id" => 2)])
        @test_throws r"Line 2 - key 'name' not found" System.Lines(d)
    end

    @testset "lines-missing-entities" begin
        @test_throws r"lines - key 'entities' not found" System.Lines(Dict{String,Any}())
    end

    @testset "lines-from-file" begin
        cd(example_data_dir) do
            d = Dict{String,Any}("file" => "lines.csv")
            lines = System.Lines(d)
            @test lines isa System.Lines
            @test length(lines) == 0
        end
    end

    @testset "lines-from-file-missing-file" begin
        cd(example_data_dir) do
            d = Dict{String,Any}("file" => "missing.csv")
            @test_throws r"missing\.csv not found!" System.Lines(d)
        end
    end

    @testset "lines-check-consistency-valid" begin
        d = Dict{String,Any}(
            "entities" => [
                deepcopy(DICT),
                merge(deepcopy(DICT), Dict{String,Any}("id" => 2, "name" => "NE-SE")),
            ],
        )
        @test isnothing(System.check_consistency(System.Lines(d)))
    end

    @testset "lines-check-consistency-duplicate-ids" begin
        d = Dict{String,Any}(
            "entities" => [
                deepcopy(DICT),
                merge(deepcopy(DICT), Dict{String,Any}("name" => "NE-SE")),
            ],
        )
        lines = System.Lines(d)
        @test_throws r"Line ids must be unique" System.check_consistency(lines)
    end

    @testset "lines-check-consistency-duplicate-names" begin
        d = Dict{String,Any}(
            "entities" =>
                [deepcopy(DICT), merge(deepcopy(DICT), Dict{String,Any}("id" => 2))],
        )
        lines = System.Lines(d)
        @test_throws r"Line names must be unique" System.check_consistency(lines)
    end
end
