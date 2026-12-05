import SDDPlab: Utils

using DataFrames

@testset "reading-utils" begin
    @testset "read_jsonc" begin
        cd(example_dir) do
            d = Utils.read_jsonc("main.jsonc")
            @test haskey(d, "inputs")
            @test_throws r"missing\.jsonc not found!" Utils.read_jsonc("missing.jsonc")
        end
    end

    @testset "read_csv" begin
        cd(example_data_dir) do
            df = Utils.read_csv("buses.csv")
            @test names(df) == ["id", "name", "deficit_cost"]
            @test_throws r"missing\.csv not found!" Utils.read_csv("missing.csv")
        end
    end
end
