function ScenariosData(d::Dict{String,Any})
    label = "scenarios"
    assert_keys(d, SCENARIOS_DATA_SCHEMA; label)
    assert_types!(d, SCENARIOS_DATA_SCHEMA; label)
    assert_keys(d["graph"], SCENARIO_GRAPH_SCHEMA; label = "graph")
    assert_types!(d["graph"], SCENARIO_GRAPH_SCHEMA; label = "graph")
    graph = Graph(d["graph"]["params"])
    inflow = InflowScenarios(d["inflow"])
    load = __single_object_factory(@__MODULE__, d["load"], LoadScenarios; label = "load")
    block_configs = __build_block_configs(d, graph)
    scenarios = ScenariosData(
        d["seed"], d["initial_season"], d["branchings"], graph, inflow, load, block_configs
    )
    check_consistency(scenarios)
    return scenarios
end

ScenariosData(filename::String) = ScenariosData(read_jsonc(filename))

function __build_block_configs(d::Dict{String,Any}, graph::Graph)::Dict{Int,BlockConfig}
    label = "scenarios"
    has_legacy = haskey(d, "blocks")
    has_per_stage = haskey(d, "stage_blocks")
    if has_legacy && has_per_stage
        error(
            "$label - Cannot specify both 'blocks' and 'stage_blocks' in scenarios config"
        )
    end

    if has_legacy
        @warn "The 'blocks' key in scenarios config is deprecated. " *
            "Use 'stage_blocks' with per-stage keys instead."
        blocks = d["blocks"]
        blocks isa Dict{String,Any} ||
            error("$label - 'blocks' must be a Dict, got $(typeof(blocks))")
        bc = BlockConfig(blocks)
        return Dict{Int,BlockConfig}(s => bc for s in unique(n.stage for n in graph.nodes))
    end

    result = Dict{Int,BlockConfig}()
    if has_per_stage
        stage_blocks = d["stage_blocks"]
        stage_blocks isa Dict ||
            error("$label - 'stage_blocks' must be a Dict, got $(typeof(stage_blocks))")
        graph_stages = Set(n.stage for n in graph.nodes)
        for (key, value) in stage_blocks
            stage = tryparse(Int, string(key))
            stage === nothing && error(
                "$label - 'stage_blocks' key '$key' is not a valid integer stage index"
            )
            if !(stage in graph_stages)
                @warn "stage_blocks key $stage does not correspond to any stage in the graph and will be ignored"
            end
            value isa Dict{String,Any} || error(
                "$label - 'stage_blocks' entry for stage $stage must be a Dict, got $(typeof(value))",
            )
            result[stage] = BlockConfig(value)
        end
    end
    return result
end

"""
    get_scenarios(files) -> ScenariosData

Extract the [`ScenariosData`](@ref) module from an `InputModule` vector.

See also: [`ScenariosData`](@ref), [`get_graph`](@ref)
"""
function get_scenarios(f::Vector{InputModule})::ScenariosData
    return get_input_module(f, ScenariosData)
end
