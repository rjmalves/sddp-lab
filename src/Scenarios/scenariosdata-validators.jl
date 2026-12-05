# SCHEMA --------------------------------------------------------------------------------------

const SCENARIOS_DATA_SCHEMA = [
    FieldRule("seed", Integer),
    FieldRule("initial_season", Integer; constraints = [positive()]),
    FieldRule("branchings", Integer; constraints = [positive()]),
    FieldRule("graph", Dict{String,Any}),
    FieldRule("inflow", Dict{String,Any}),
    FieldRule("load", Dict{String,Any}),
]

const SCENARIO_GRAPH_SCHEMA = [FieldRule("params", Dict{String,Any})]

# CONSISTENCY ---------------------------------------------------------------------------------

function check_consistency(s::ScenariosData)
    check_consistency(s.graph)
    if s.load isa DeterministicLoad
        check_consistency(s.load)
        __check_load_node_references(s.load, s.graph)
    end
    __check_block_duration_sums(s.block_configs, s.graph)
    return nothing
end

function __check_load_node_references(load::DeterministicLoad, graph::Graph)
    graph_node_ids = Set([n.id for n in graph.nodes])
    for v in load.values
        v.node_id in graph_node_ids ||
            error("Load - node_id ($(v.node_id)) not found in graph")
    end

    non_root_node_ids = setdiff(graph_node_ids, Set([get_root_node_id(graph)]))
    load_bus_ids = Set([v.bus_id for v in load.values])
    for node_id in non_root_node_ids, bus_id in load_bus_ids
        has_entry = any(v -> v.bus_id == bus_id && v.node_id == node_id, load.values)
        has_entry ||
            @warn "No load value for bus_id=$bus_id at graph node_id=$node_id, will default to 0.0"
    end
    return nothing
end

function __check_block_duration_sums(block_configs::Dict{Int,BlockConfig}, graph::Graph)
    stage_taus = Dict{Int,Float64}()
    for node in graph.nodes
        if !haskey(stage_taus, node.stage)
            stage_taus[node.stage] =
                Float64(Dates.value(node.end_datetime - node.start_datetime)) / 3_600_000.0
        end
    end

    for (stage, bc) in block_configs
        has_blocks(bc) && haskey(stage_taus, stage) || continue
        tau = stage_taus[stage]
        block_sum = sum(b.duration_hours for b in bc.blocks)
        abs(block_sum - tau) > 1e-3 && error(
            "Stage $stage: block durations sum to $block_sum hours " *
            "but stage duration is $tau hours (from graph datetimes). " *
            "Block durations must equal the stage duration.",
        )
    end
    return nothing
end
