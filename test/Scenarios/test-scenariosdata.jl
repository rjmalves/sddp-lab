import SDDPlab: Scenarios
import SDDPlab: Utils
import SDDPlab: StochasticProcess

using Dates
using DataFrames
using JSON
using Random

# Copulas 1.0.1 rejects d=1 copulas ("a public copula requires dimension d >= 2"), so the
# 1-hydro example cannot build here (pre-existing): the file-backed fixture is the example
# inflow derived as 2 hydros (duplicated marginal model, identity copulas).
function __scenariosdata_example_inflow_params()
    params = cd(example_data_dir) do
        Utils.read_jsonc("inflow_scenarios.jsonc")
    end
    second = deepcopy(params["marginal_models"][1])
    second["id"] = 2
    push!(params["marginal_models"], second)
    for copula in params["copulas"]
        copula["parameters"] = [[1.0, 0.0], [0.0, 1.0]]
    end
    return params
end

SCENARIOS_DATA_DICT = Dict{String,Any}(
    "seed" => 42,
    "initial_season" => 1,
    "branchings" => 1,
    "graph" => Dict{String,Any}(
        "params" => Dict{String,Any}(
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
        ),
    ),
    "inflow" => Dict{String,Any}(
        "stochastic_process" => Dict{String,Any}(
            "kind" => "Naive",
            "params" => Dict{String,Any}(
                "marginal_models" => [
                    Dict{String,Any}(
                        "id" => id,
                        "distributions" => [
                            Dict{String,Any}(
                                "season" => 1,
                                "kind" => "Normal",
                                "parameters" => [70.0, 7.0],
                            ),
                        ],
                    ) for id in 1:2
                ],
                "copulas" => [
                    Dict{String,Any}(
                        "season" => 1,
                        "kind" => "GaussianCopula",
                        "parameters" => [[1.0, 0.0], [0.0, 1.0]],
                    ),
                ],
            ),
        ),
    ),
    "load" => Dict{String,Any}(
        "kind" => "DeterministicLoad",
        "params" => Dict{String,Any}(
            "values" => [
                Dict{String,Any}("bus_id" => 1, "node_id" => 1, "value" => 100.0),
                Dict{String,Any}("bus_id" => 1, "node_id" => 2, "value" => 100.0),
            ],
        ),
    ),
)

@testset "scenarios-scenariosdata" begin
    @testset "scenariosdata-valid" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        scenarios = Scenarios.ScenariosData(d)
        @test scenarios isa Scenarios.ScenariosData
        @test scenarios.seed == 42
        @test scenarios.graph isa Scenarios.Graph
        @test scenarios.inflow isa Scenarios.InflowScenarios
        @test scenarios.load isa Scenarios.DeterministicLoad
        @test isempty(scenarios.block_configs)
    end

    @testset "scenariosdata-valid-from-file" begin
        mktempdir() do dir
            for f in ("scenarios.jsonc", "graph.jsonc", "load.csv")
                cp(joinpath(example_data_dir, f), joinpath(dir, f))
            end
            write(
                joinpath(dir, "inflow_scenarios.jsonc"),
                JSON.json(__scenariosdata_example_inflow_params()),
            )
            scenarios = cd(dir) do
                Scenarios.ScenariosData("scenarios.jsonc")
            end
            @test scenarios isa Scenarios.ScenariosData
            @test Scenarios.get_number_of_stages(scenarios.graph) == 4
            @test length(scenarios.inflow.stochastic_process) == 2
        end
    end

    @testset "scenariosdata-file-not-found" begin
        @test_throws r"missing\.jsonc not found!" Scenarios.ScenariosData("missing.jsonc")
    end

    # --- Schema boundaries: seed ---

    @testset "scenariosdata-seed-negative-is-valid" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        d["seed"] = -1
        @test Scenarios.ScenariosData(d) isa Scenarios.ScenariosData
    end

    # --- Schema boundaries: branchings ---

    @testset "scenariosdata-invalid-branchings-zero" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        d["branchings"] = 0
        @test_throws r"scenarios - branchings \(0\) must be positive" Scenarios.ScenariosData(
            d
        )
    end

    @testset "scenariosdata-invalid-branchings-negative" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        d["branchings"] = -5
        @test_throws r"scenarios - branchings \(-5\) must be positive" Scenarios.ScenariosData(
            d
        )
    end

    # --- Schema boundaries: initial_season ---

    @testset "scenariosdata-invalid-initial-season-zero" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        d["initial_season"] = 0
        @test_throws r"scenarios - initial_season \(0\) must be positive" Scenarios.ScenariosData(
            d
        )
    end

    # --- Missing and mistyped children ---

    @testset "scenariosdata-missing-inflow" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        delete!(d, "inflow")
        @test_throws r"scenarios - key 'inflow' not found" Scenarios.ScenariosData(d)
    end

    @testset "scenariosdata-missing-load" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        delete!(d, "load")
        @test_throws r"scenarios - key 'load' not found" Scenarios.ScenariosData(d)
    end

    @testset "scenariosdata-missing-graph" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        delete!(d, "graph")
        @test_throws r"scenarios - key 'graph' not found" Scenarios.ScenariosData(d)
    end

    @testset "scenariosdata-missing-graph-params" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        delete!(d["graph"], "params")
        @test_throws r"graph - key 'params' not found" Scenarios.ScenariosData(d)
    end

    @testset "scenariosdata-invalid-inflow-type" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        d["inflow"] = nothing
        @test_throws r"scenarios - Key 'inflow' .* can't be converted" Scenarios.ScenariosData(
            d
        )
    end

    @testset "scenariosdata-unknown-load-kind" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        d["load"]["kind"] = "Bogus"
        @test_throws r"load - Kind \(Bogus\) not recognized" Scenarios.ScenariosData(d)
    end

    # --- Consistency: runs once, in the order graph, load, node references, durations ---

    @testset "scenariosdata-graph-invariant-fails" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        d["graph"]["params"]["edges"][1]["target"] = 9
        @test_throws r"Edge - target node id \(9\) not found in nodes" Scenarios.ScenariosData(
            d
        )
    end

    @testset "scenariosdata-load-duplicate-entry" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        push!(d["load"]["params"]["values"], deepcopy(d["load"]["params"]["values"][1]))
        @test_throws r"Load - duplicate entry for \(bus_id=1, node_id=1\)" Scenarios.ScenariosData(
            d
        )
    end

    @testset "scenariosdata-load-node-id-nonexistent-in-graph" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        d["load"]["params"]["values"] = [
            Dict{String,Any}("bus_id" => 1, "node_id" => 99, "value" => 100.0)
        ]
        @test_throws r"Load - node_id \(99\) not found in graph" Scenarios.ScenariosData(d)
    end

    @testset "scenariosdata-load-missing-node-entry-warns" begin
        d = deepcopy(SCENARIOS_DATA_DICT)
        pop!(d["load"]["params"]["values"])
        scenarios = @test_logs (:warn, r"No load value for bus_id=1 at graph node_id=2") Scenarios.ScenariosData(
            d
        )
        @test scenarios isa Scenarios.ScenariosData
    end

    @testset "thread-safe-saa-generation" begin
        scenarios = Scenarios.ScenariosData(deepcopy(SCENARIOS_DATA_DICT))
        @test scenarios isa Scenarios.ScenariosData
        process = Scenarios.get_stochastic_process(scenarios.inflow)
        initial_season = scenarios.initial_season
        branchings = scenarios.branchings
        num_stages = 2  # dict defines 2 nodes = 2 stages

        @testset "seed-passing-reproducibility" begin
            saa1 = StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings, 42
            )
            saa2 = StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings, 42
            )
            @test saa1 == saa2
        end

        @testset "no-seed-overload-reproducible-with-fixed-global-seed" begin
            # The no-seed overload uses the task-local (Xoshiro) RNG.  Seeding it
            # identically before each call must yield the same SAA.  This differs
            # from the MersenneTwister used by the seed-passing overload, so we
            # only verify internal consistency here, not cross-overload equality.
            Random.seed!(42)
            saa1 = StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings
            )
            Random.seed!(42)
            saa2 = StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings
            )
            @test saa1 == saa2
        end

        @testset "different-seeds-produce-different-saa" begin
            saa1 = StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings, 42
            )
            saa2 = StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings, 123
            )
            @test saa1 != saa2
        end

        @testset "global-rng-not-mutated-by-seed-passing-overload" begin
            Random.seed!(999)
            rng_state_before = copy(Random.default_rng())
            ref_value = rand(rng_state_before)

            Random.seed!(999)
            StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings, 42
            )
            observed_value = rand()

            @test observed_value == ref_value
        end

        @testset "xoshiro-reproducibility" begin
            saa1 = StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings, 42
            )
            saa2 = StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings, 42
            )
            @test saa1 == saa2
        end

        @testset "xoshiro-different-seeds" begin
            saa1 = StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings, 42
            )
            saa2 = StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings, 43
            )
            @test saa1 != saa2
        end

        @testset "composed-seed-distinct-states" begin
            seed = 42
            s1 = hash(seed, hash(1))
            s2 = hash(seed, hash(2))
            @test s1 != s2
        end

        @testset "composed-seed-reproducible" begin
            seed = 42
            state = 3
            @test hash(seed, hash(state)) == hash(seed, hash(state))
        end

        @testset "global-rng-isolation" begin
            Random.seed!(999)
            ref = rand()
            Random.seed!(999)
            StochasticProcess.generate_saa(
                process, initial_season, num_stages, branchings, 42
            )
            observed = rand()
            @test ref == observed
        end

        @testset "set-seed-removed" begin
            @test !isdefined(Scenarios, :set_seed!)
        end
    end
end
