import SDDPlab: Utils

using DataFrames

@testset "validation-utils" begin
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
