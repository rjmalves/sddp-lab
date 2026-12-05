import SDDPlab: Utils

using DataFrames

module FactoryStub
abstract type Shape end
struct Circle <: Shape
    r::Float64
end
Circle(d::Dict{String,Any}) = Circle(d["r"])
struct Plain
    x::Int
end
Plain(d::Dict{String,Any}) = Plain(d["x"])
end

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

    @testset "single_object_factory" begin
        circle = Dict{String,Any}(
            "kind" => "Circle", "params" => Dict{String,Any}("r" => 2.0)
        )
        factory(d) = Utils.__single_object_factory(
            FactoryStub, d, FactoryStub.Shape; label = "shape"
        )

        @test factory(deepcopy(circle)) isa FactoryStub.Circle

        d = deepcopy(circle)
        d["kind"] = "Square"
        @test_throws r"shape - Kind \(Square\) not recognized" factory(d)

        d = deepcopy(circle)
        d["kind"] = "Plain"
        d["params"] = Dict{String,Any}("x" => 1)
        @test_throws r"shape - Kind \(Plain\) is not a .*Shape" factory(d)

        d = deepcopy(circle)
        d["kind"] = "eval"
        @test_throws r"is not a" factory(d)

        d = deepcopy(circle)
        delete!(d, "params")
        @test_throws r"shape - key 'params' not found" factory(d)

        d = deepcopy(circle)
        d["kind"] = 1
        @test_throws r"shape - Kind \(1\) not recognized" factory(d)
    end
end
