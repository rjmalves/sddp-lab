import SDDPlab: Utils

using DataFrames

@testset "reading-utils" begin
    @testset "read_jsonc" begin
        e = CompositeException()
        d = __with_case_dir(() -> Utils.read_jsonc("main.jsonc", e), example_dir)
        @test length(e) == 0
        @test haskey(d, "inputs")
    end

    @testset "read_csv" begin
        e = CompositeException()
        df = __with_case_dir(() -> Utils.read_csv("buses.csv", e), example_data_dir)
        @test length(e) == 0
        @test names(df) == ["id", "name", "deficit_cost"]
        @test df[1, "deficit_cost"] == 50.0
    end

    @testset "get_dataframe_columns_for_default_value_fill" begin
        df = DataFrame(; a = [1, 2], b = [2, missing])
        columns, data_types = Utils.__get_dataframe_columns_for_default_value_fill(df)
        @test columns[1] == "b"
        @test data_types[1] <: Integer
    end

    @testset "__fill_default_values!" begin
        df = DataFrame(; a = [1, 2], b = [2, missing])
        default_values = Dict{String,Any}("b" => 3)
        Utils.__fill_default_values!(df, default_values)
        columns, data_types = Utils.__get_dataframe_columns_for_default_value_fill(df)
        @test length(columns) == 0
    end
end