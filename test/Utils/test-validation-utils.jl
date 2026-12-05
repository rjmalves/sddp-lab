import SDDPlab: Utils

using DataFrames

DICT = Dict("a" => 1, "b" => "string", "c" => [[1, 2], [3, 4]])

@testset "validation-utils" begin
    @testset "validate_keys" begin
        d, e = __renew(DICT)
        @test Utils.__validate_keys!(d, ["a", "b", "c"], e)

        d = __remove_key(d, "a")
        valid = Utils.__validate_keys!(d, ["a", "b", "c"], e)
        @test valid == false
        @test length(e) == 1
        @test e.exceptions[1].msg == "Key 'a' not found in dictionary"

        # chaves extras sao permitidas, contanto que todas as necessarias existam
        d, e = __renew(DICT)
        d["d"] = 2
        valid = Utils.__validate_keys!(d, ["a", "b", "c"], e)
        @test valid == true
    end

    @testset "validate_key_types" begin
        d, e = __renew(DICT)
        @test Utils.__validate_key_types!(
            d, ["a", "b", "c"], [Int, String, Vector{Vector{Int}}], e
        )

        valid = Utils.__validate_key_types!(
            d, ["a", "b", "c"], [Int, String, Vector{Vector{Float64}}], e
        )
        @test valid == true
        @test d["c"][1][1] == 1.0

        valid = Utils.__validate_key_types!(
            d, ["a", "b", "c"], [String, String, Vector{Vector{Float64}}], e
        )
        @test valid == true
        @test d["a"] == "1"

        d, e = __renew(DICT)
        valid = Utils.__validate_key_types!(
            d, ["a", "b", "c"], [Int, String, Matrix{Int}], e
        )
        @test valid == true
        @test d["c"] == [1 2; 3 4]

        d, e = __renew(DICT)
        valid = Utils.__validate_key_types!(d, ["a", "b", "c"], [Int, String, Int], e)
        @test valid == false
        @test length(e) == 1
        @test e.exceptions[1].msg ==
            "Key 'c' ([[1, 2], [3, 4]]) can't be converted to Int64"
    end

    @testset "validate_file" begin
        cd(example_dir) do
            @test Utils.__validate_file!("main.jsonc") === nothing
            @test_throws r"non-existent-file not found!" Utils.__validate_file!(
                "non-existent-file"
            )
        end
    end

    @testset "validate_directory" begin
        cd(example_dir) do
            @test Utils.__validate_directory!("data") === nothing
            @test_throws r"non-existent-dir not found!" Utils.__validate_directory!(
                "non-existent-dir"
            )
        end
    end

    @testset "dataframe_to_dict" begin
        df = DataFrame(; a = [1, 2], b = ["a", "b"])
        d = Utils.__dataframe_to_dict(df)
        @test d == [Dict("a" => 1, "b" => "a"), Dict("a" => 2, "b" => "b")]
    end

    @testset "validate_required_default_values" begin
        entities = [
            Dict{String,Any}("a" => 1, "b" => 2), Dict{String,Any}("a" => 1, "b" => missing)
        ]

        default_values = Dict{String,Any}("a" => 1, "b" => 2)
        @test Utils.__validate_required_default_values!(entities, default_values) ===
            nothing

        default_values = Dict{String,Any}("a" => 1)
        @test_throws r"^Key 'b' requires a default value" Utils.__validate_required_default_values!(
            entities, default_values
        )
        @test_throws r"buses - Key 'b' requires a default value" Utils.__validate_required_default_values!(
            entities, default_values; label = "buses"
        )
    end
end
