import SDDPlab: Engines, Utils

function __inn_build(kind::String, params::Dict{String,Any})
    return Utils.__single_object_factory(
        Engines,
        Dict{String,Any}("kind" => kind, "params" => params),
        Engines.InflowNonNegativity;
        label = "inflow_non_negativity",
    )
end

@testset "inflow-non-negativity-kinds" begin
    @testset "inflow-none-valid" begin
        @test __inn_build("InflowNone", Dict{String,Any}()) isa Engines.InflowNone
    end

    @testset "inflow-truncation-valid" begin
        @test __inn_build("InflowTruncation", Dict{String,Any}()) isa
            Engines.InflowTruncation
    end

    @testset "inflow-penalty-valid" begin
        kind = __inn_build("InflowPenalty", Dict{String,Any}("penalty_cost" => 100.0))
        @test kind isa Engines.InflowPenalty
        @test kind.penalty_cost == 100.0
    end

    @testset "inflow-penalty-integer-cost" begin
        kind = __inn_build("InflowPenalty", Dict{String,Any}("penalty_cost" => 5))
        @test kind isa Engines.InflowPenalty
        @test kind.penalty_cost == 5.0
    end

    @testset "inflow-penalty-smallest-positive-cost" begin
        kind = __inn_build("InflowPenalty", Dict{String,Any}("penalty_cost" => 1e-12))
        @test kind isa Engines.InflowPenalty
        @test kind.penalty_cost == 1e-12
    end

    @testset "inflow-penalty-zero-cost" begin
        @test_throws r"InflowPenalty - penalty_cost \(0\.0\) must be positive" __inn_build(
            "InflowPenalty", Dict{String,Any}("penalty_cost" => 0.0)
        )
    end

    @testset "inflow-penalty-missing-cost" begin
        @test_throws r"InflowPenalty - key 'penalty_cost' not found" __inn_build(
            "InflowPenalty", Dict{String,Any}()
        )
    end

    @testset "inflow-truncation-with-penalty-valid" begin
        kind = __inn_build(
            "InflowTruncationWithPenalty", Dict{String,Any}("penalty_cost" => 250.0)
        )
        @test kind isa Engines.InflowTruncationWithPenalty
        @test kind.penalty_cost == 250.0
    end

    @testset "inflow-truncation-with-penalty-zero-cost" begin
        @test_throws r"InflowTruncationWithPenalty - penalty_cost \(0\.0\) must be positive" __inn_build(
            "InflowTruncationWithPenalty", Dict{String,Any}("penalty_cost" => 0.0)
        )
    end

    @testset "inflow-truncation-with-penalty-missing-cost" begin
        @test_throws r"InflowTruncationWithPenalty - key 'penalty_cost' not found" __inn_build(
            "InflowTruncationWithPenalty", Dict{String,Any}()
        )
    end

    @testset "slot-guard-rejects-parallel-kind" begin
        @test_throws r"inflow_non_negativity - Kind \(Serial\) is not a" __inn_build(
            "Serial", Dict{String,Any}()
        )
    end
end
