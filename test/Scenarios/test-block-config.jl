import SDDPlab: Scenarios

BLOCK_CONFIG_DICT = Dict{String,Any}(
    "mode" => "parallel",
    "definitions" => [
        Dict{String,Any}("name" => "peak", "duration_hours" => 6.0),
        Dict{String,Any}("name" => "offpeak", "duration_hours" => 18.0),
    ],
)

@testset "scenarios-block-config" begin

    # --- Valid construction ---

    @testset "block-config-valid-parsing" begin
        bc = Scenarios.BlockConfig(deepcopy(BLOCK_CONFIG_DICT))
        @test bc isa Scenarios.BlockConfig
        @test bc.mode == :parallel
        @test length(bc.blocks) == 2
        @test bc.blocks[1].name == "peak"
        @test bc.blocks[1].duration_hours == 6.0
        @test bc.blocks[2].name == "offpeak"
        @test bc.blocks[2].duration_hours == 18.0
    end

    @testset "block-config-chronological-mode" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["mode"] = "chronological"
        d["definitions"] = [
            Dict{String,Any}("name" => "b1", "duration_hours" => 8.0),
            Dict{String,Any}("name" => "b2", "duration_hours" => 8.0),
            Dict{String,Any}("name" => "b3", "duration_hours" => 8.0),
        ]
        bc = Scenarios.BlockConfig(d)
        @test bc isa Scenarios.BlockConfig
        @test bc.mode == :chronological
        @test length(bc.blocks) == 3
    end

    @testset "block-config-integer-duration-is-float" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["definitions"][1]["duration_hours"] = 6
        bc = Scenarios.BlockConfig(d)
        @test bc.blocks[1].duration_hours === 6.0
    end

    # --- Mode ---

    @testset "block-config-missing-mode" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        delete!(d, "mode")
        @test_throws r"Blocks config - key 'mode' not found" Scenarios.BlockConfig(d)
    end

    @testset "block-config-invalid-mode" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["mode"] = "bogus"
        @test_throws r"Blocks config - 'mode' must be 'parallel' or 'chronological', got 'bogus'" Scenarios.BlockConfig(
            d
        )
    end

    @testset "block-config-mode-wrong-type" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["mode"] = 1
        @test_throws r"Blocks config - 'mode' must be a String, got Int64" Scenarios.BlockConfig(
            d
        )
    end

    # --- Definitions container ---

    @testset "block-config-missing-definitions" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        delete!(d, "definitions")
        @test_throws r"Blocks config - key 'definitions' not found" Scenarios.BlockConfig(d)
    end

    @testset "block-config-definitions-not-a-vector" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["definitions"] = "peak"
        @test_throws r"Blocks config - 'definitions' must be a Vector" Scenarios.BlockConfig(
            d
        )
    end

    @testset "block-config-empty-definitions" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["definitions"] = []
        @test_throws r"Blocks config - 'definitions' must have at least one block" Scenarios.BlockConfig(
            d
        )
    end

    # --- Definition entries ---

    @testset "block-config-definition-not-a-dict" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["definitions"] = ["peak"]
        @test_throws r"Block definition 1 must be a Dict" Scenarios.BlockConfig(d)
    end

    @testset "block-config-missing-name" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        delete!(d["definitions"][1], "name")
        @test_throws r"Block definition 1 missing or invalid 'name'" Scenarios.BlockConfig(
            d
        )
    end

    @testset "block-config-duplicate-names" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["definitions"][2]["name"] = "peak"
        @test_throws r"Blocks config - Block definition 2 has duplicate name 'peak'" Scenarios.BlockConfig(
            d
        )
    end

    @testset "block-config-missing-duration" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        delete!(d["definitions"][1], "duration_hours")
        @test_throws r"Block definition 1 missing or invalid 'duration_hours'" Scenarios.BlockConfig(
            d
        )
    end

    @testset "block-config-negative-duration" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["definitions"][1]["duration_hours"] = -5.0
        @test_throws r"Block definition 1 'duration_hours' must be positive" Scenarios.BlockConfig(
            d
        )
    end

    @testset "block-config-zero-duration" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["definitions"][1]["duration_hours"] = 0.0
        @test_throws r"Block definition 1 'duration_hours' must be positive" Scenarios.BlockConfig(
            d
        )
    end

    # --- First failure wins ---

    @testset "block-config-missing-keys-reported-before-mode" begin
        d = Dict{String,Any}("mode" => "bogus")
        @test_throws r"Blocks config - key 'definitions' not found" Scenarios.BlockConfig(d)
    end

    @testset "block-config-mode-reported-before-definitions" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["mode"] = "bogus"
        d["definitions"] = []
        @test_throws r"'mode' must be 'parallel' or 'chronological'" Scenarios.BlockConfig(
            d
        )
    end

    @testset "block-config-first-definition-error-wins" begin
        d = deepcopy(BLOCK_CONFIG_DICT)
        d["definitions"][1]["duration_hours"] = -5.0
        d["definitions"][2]["name"] = "peak"
        @test_throws r"Block definition 1 'duration_hours' must be positive" Scenarios.BlockConfig(
            d
        )
    end
end
