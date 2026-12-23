import SDDPlab: Scenarios

DETERMINISTIC_LOAD_DICT = Dict{String,Any}(
    "values" => [Dict{String,Any}("bus_id" => 1, "node_id" => 1, "value" => 100.0)]
)

MULTI_VALUE_LOAD_DICT = Dict{String,Any}(
    "values" => [
        Dict{String,Any}("bus_id" => 1, "node_id" => 1, "value" => 100.0),
        Dict{String,Any}("bus_id" => 1, "node_id" => 2, "value" => 150.0),
        Dict{String,Any}("bus_id" => 2, "node_id" => 1, "value" => 200.0),
        Dict{String,Any}("bus_id" => 2, "node_id" => 2, "value" => 250.0),
    ],
)

@testset "scenarios-load" begin

    # --- Valid construction ---

    @testset "deterministic-load-valid" begin
        d = deepcopy(DETERMINISTIC_LOAD_DICT)
        @test Scenarios.DeterministicLoad(d) isa Scenarios.DeterministicLoad
    end

    @testset "deterministic-load-valid-multi-value" begin
        d = deepcopy(MULTI_VALUE_LOAD_DICT)
        load = Scenarios.DeterministicLoad(d)
        @test load isa Scenarios.DeterministicLoad
        @test length(load.values) == 4
    end

    # --- Missing/invalid keys ---

    @testset "deterministic-load-invalid-key" begin
        d = deepcopy(DETERMINISTIC_LOAD_DICT)
        pop!(d, "values")
        @test_throws r"Load - key 'values' not found" Scenarios.DeterministicLoad(d)
    end

    @testset "deterministic-load-invalid-type" begin
        d = deepcopy(DETERMINISTIC_LOAD_DICT)
        d["values"] = nothing
        @test_throws r"Load - Key 'values' \(nothing\) can't be converted" Scenarios.DeterministicLoad(
            d
        )
    end

    @testset "deterministic-load-empty-values" begin
        d = Dict{String,Any}("values" => Dict{String,Any}[])
        @test_throws r"Load - values .* must be non-empty" Scenarios.DeterministicLoad(d)
    end

    # --- DeterministicLoadValue tests ---

    @testset "deterministic-load-value-valid" begin
        d = Dict{String,Any}("bus_id" => 1, "node_id" => 2, "value" => 100.0)
        v = Scenarios.DeterministicLoadValue(d)
        @test v isa Scenarios.DeterministicLoadValue
        @test v.bus_id == 1
        @test v.node_id == 2
        @test v.value == 100.0
        @test v.block_name == ""
    end

    @testset "deterministic-load-value-block-name" begin
        d = Dict{String,Any}(
            "bus_id" => 1, "node_id" => 2, "value" => 100.0, "block" => "peak"
        )
        @test Scenarios.DeterministicLoadValue(d).block_name == "peak"
    end

    @testset "deterministic-load-value-missing-value" begin
        d = Dict{String,Any}("bus_id" => 1, "node_id" => 2)
        @test_throws r"Load - key 'value' not found" Scenarios.DeterministicLoadValue(d)
    end

    @testset "deterministic-load-value-invalid-bus-id-zero" begin
        d = Dict{String,Any}("bus_id" => 0, "node_id" => 1, "value" => 100.0)
        @test_throws r"Load - bus_id \(0\) must be positive" Scenarios.DeterministicLoadValue(
            d
        )
    end

    @testset "deterministic-load-value-invalid-node-id-zero" begin
        d = Dict{String,Any}("bus_id" => 1, "node_id" => 0, "value" => 100.0)
        @test_throws r"Load - node_id \(0\) must be positive" Scenarios.DeterministicLoadValue(
            d
        )
    end

    @testset "deterministic-load-value-negative-value-allowed" begin
        d = Dict{String,Any}("bus_id" => 1, "node_id" => 1, "value" => -50.0)
        v = Scenarios.DeterministicLoadValue(d)
        @test v isa Scenarios.DeterministicLoadValue
        @test v.value == -50.0
    end

    @testset "deterministic-load-invalid-row-throws" begin
        d = deepcopy(MULTI_VALUE_LOAD_DICT)
        d["values"][3]["bus_id"] = 0
        @test_throws r"Load - bus_id \(0\) must be positive" Scenarios.DeterministicLoad(d)
    end

    # --- Consistency ---

    @testset "deterministic-load-duplicate-bus-node-pair" begin
        d = Dict{String,Any}(
            "values" => [
                Dict{String,Any}("bus_id" => 1, "node_id" => 1, "value" => 100.0),
                Dict{String,Any}("bus_id" => 1, "node_id" => 1, "value" => 200.0),
            ],
        )
        load = Scenarios.DeterministicLoad(d)
        @test_throws r"Load - duplicate entry for \(bus_id=1, node_id=1\)" Scenarios.check_consistency(
            load
        )
    end

    @testset "deterministic-load-duplicate-bus-node-block" begin
        d = Dict{String,Any}(
            "values" => [
                Dict{String,Any}(
                    "bus_id" => 1, "node_id" => 1, "value" => 100.0, "block" => "peak"
                ),
                Dict{String,Any}(
                    "bus_id" => 1, "node_id" => 1, "value" => 200.0, "block" => "peak"
                ),
            ],
        )
        load = Scenarios.DeterministicLoad(d)
        @test_throws r"Load - duplicate entry for \(bus_id=1, node_id=1, block='peak'\)" Scenarios.check_consistency(
            load
        )
    end

    @testset "deterministic-load-same-bus-node-different-blocks" begin
        d = Dict{String,Any}(
            "values" => [
                Dict{String,Any}(
                    "bus_id" => 1, "node_id" => 1, "value" => 100.0, "block" => "peak"
                ),
                Dict{String,Any}(
                    "bus_id" => 1,
                    "node_id" => 1,
                    "value" => 200.0,
                    "block" => "offpeak",
                ),
            ],
        )
        load = Scenarios.DeterministicLoad(d)
        @test isnothing(Scenarios.check_consistency(load))
    end

    @testset "deterministic-load-consistency-valid" begin
        load = Scenarios.DeterministicLoad(deepcopy(MULTI_VALUE_LOAD_DICT))
        @test isnothing(Scenarios.check_consistency(load))
    end

    # --- CSV-backed load ---

    @testset "deterministic-load-from-file" begin
        cd(example_data_dir) do
            load = Scenarios.DeterministicLoad(Dict{String,Any}("file" => "load.csv"))
            @test load isa Scenarios.DeterministicLoad
            @test length(load.values) > 0
            @test Scenarios.__get_load(1, 2, load) == 75.0
        end
    end

    @testset "deterministic-load-from-file-with-blocks" begin
        # 1dtoy with peak/shoulder/offpeak blocks (see test/variants.jl)
        cd(joinpath(__blocks_toy(), "data")) do
            load = Scenarios.DeterministicLoad(Dict{String,Any}("file" => "load.csv"))
            @test load isa Scenarios.DeterministicLoad
            @test Set(v.block_name for v in load.values) ==
                Set(["peak", "shoulder", "offpeak"])
            @test isnothing(Scenarios.check_consistency(load))
        end
    end

    @testset "deterministic-load-from-file-missing-file" begin
        cd(example_data_dir) do
            @test_throws r"missing\.csv not found!" Scenarios.DeterministicLoad(
                Dict{String,Any}("file" => "missing.csv")
            )
        end
    end

    @testset "deterministic-load-from-file-invalid-row" begin
        mktempdir() do dir
            write(joinpath(dir, "load.csv"), "bus_id ,node_id ,value\n0 ,1 ,10.0\n")
            cd(dir) do
                @test_throws r"Load - bus_id \(0\) must be positive" Scenarios.DeterministicLoad(
                    Dict{String,Any}("file" => "load.csv")
                )
            end
        end
    end

    @testset "deterministic-load-from-file-empty-file" begin
        mktempdir() do dir
            write(joinpath(dir, "load.csv"), "bus_id ,node_id ,value\n")
            cd(dir) do
                @test_throws r"Load - values .* must be non-empty" Scenarios.DeterministicLoad(
                    Dict{String,Any}("file" => "load.csv")
                )
            end
        end
    end

    # --- Load lookup function ---

    @testset "deterministic-load-lookup-existing" begin
        load = Scenarios.DeterministicLoad(deepcopy(MULTI_VALUE_LOAD_DICT))
        @test Scenarios.__get_load(1, 1, load) == 100.0
        @test Scenarios.__get_load(1, 2, load) == 150.0
        @test Scenarios.__get_load(2, 1, load) == 200.0
        @test Scenarios.__get_load(2, 2, load) == 250.0
    end

    @testset "deterministic-load-lookup-missing-defaults-to-zero" begin
        load = Scenarios.DeterministicLoad(deepcopy(DETERMINISTIC_LOAD_DICT))
        result = @test_logs (:warn,) Scenarios.__get_load(99, 99, load)
        @test result == 0.0
    end

    # --- Load-graph consistency validation ---

    @testset "deterministic-load-node-id-nonexistent-in-graph" begin
        graph_d = Dict{String,Any}(
            "nodes" => [
                Dict{String,Any}(
                    "id" => 1,
                    "stage" => 1,
                    "start_datetime" => "2024-01-01",
                    "end_datetime" => "2024-02-01",
                ),
                Dict{String,Any}(
                    "id" => 2,
                    "stage" => 2,
                    "start_datetime" => "2024-02-01",
                    "end_datetime" => "2024-03-01",
                ),
            ],
            "edges" => [
                Dict{String,Any}(
                    "source" => 1,
                    "target" => 2,
                    "probability" => 1.0,
                    "discount_rate" => 0.0,
                ),
            ],
        )
        graph = Scenarios.Graph(graph_d)
        load = Scenarios.DeterministicLoad([Scenarios.DeterministicLoadValue(1, 99, 100.0)])
        @test_throws r"Load - node_id \(99\) not found in graph" Scenarios.__check_load_node_references(
            load, graph
        )
    end
end
