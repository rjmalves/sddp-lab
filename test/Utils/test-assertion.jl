import SDDPlab: Utils

@testset "assertion" begin
    @testset "assert_keys-vector" begin
        @testset "all keys present" begin
            d = Dict{String,Any}("id" => 1, "name" => "Bus 1")
            @test Utils.assert_keys(d, ["id", "name"]; label = "Bus 1") === nothing
        end

        @testset "missing key" begin
            d = Dict{String,Any}("id" => 1)
            @test_throws r"Bus 1 - key 'name' not found" Utils.assert_keys(
                d, ["id", "name"]; label = "Bus 1"
            )
        end

        @testset "empty label has no prefix" begin
            d = Dict{String,Any}("id" => 1)
            @test_throws r"^key 'name' not found" Utils.assert_keys(d, ["id", "name"])
        end
    end

    @testset "assert_keys-schema" begin
        schema = [
            Utils.FieldRule("id", Integer),
            Utils.FieldRule("name", String; required = false),
        ]

        @testset "required key enforced" begin
            d = Dict{String,Any}("name" => "Bus 1")
            @test_throws r"Bus 1 - key 'id' not found" Utils.assert_keys(
                d, schema; label = "Bus 1"
            )
        end

        @testset "absent optional key does not throw" begin
            d = Dict{String,Any}("id" => 1)
            @test Utils.assert_keys(d, schema; label = "Bus 1") === nothing
        end
    end

    @testset "assert_types!" begin
        schema = [
            Utils.FieldRule("id", Integer; constraints = [Utils.positive()]),
            Utils.FieldRule("deficit_cost", Real; constraints = [Utils.positive()]),
        ]

        @testset "in-place coercion" begin
            d = Dict{String,Any}("id" => 1.0, "deficit_cost" => 10.0)
            @test Utils.assert_types!(d, schema; label = "Bus 1") === nothing
            @test d["id"] isa Integer
        end

        @testset "parse failure" begin
            d = Dict{String,Any}("id" => 1, "deficit_cost" => "abc")
            @test_throws r"Bus 1 - Key 'deficit_cost' \(abc\) can't be converted to Real" Utils.assert_types!(
                d, schema; label = "Bus 1"
            )
        end

        @testset "constraint failure" begin
            d = Dict{String,Any}("id" => 1, "deficit_cost" => -1.0)
            @test_throws r"Bus 1 - deficit_cost \(-1.0\) must be positive" Utils.assert_types!(
                d, schema; label = "Bus 1"
            )
        end

        @testset "absent optional key is skipped" begin
            optional = [
                Utils.FieldRule("id", Integer),
                Utils.FieldRule(
                    "deficit_cost", Real; required = false, constraints = [Utils.positive()]
                ),
            ]
            d = Dict{String,Any}("id" => 1)
            @test Utils.assert_types!(d, optional; label = "Bus 1") === nothing
            @test !haskey(d, "deficit_cost")
        end

        @testset "first invalid rule in schema order is reported" begin
            d = Dict{String,Any}("id" => -1, "deficit_cost" => -1.0)
            @test_throws r"^Bus 1 - id \(-1\) must be positive$" Utils.assert_types!(
                d, schema; label = "Bus 1"
            )
            @test_throws r"^Bus 1 - deficit_cost \(-1.0\) must be positive$" Utils.assert_types!(
                d, reverse(schema); label = "Bus 1"
            )
        end
    end

    @testset "assert_unique" begin
        @test Utils.assert_unique([1, 2], "Bus ids") === nothing
        @test_throws r"Bus ids must be unique" Utils.assert_unique([1, 1], "Bus ids")
    end
end
