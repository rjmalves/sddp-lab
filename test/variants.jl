# Variants of the 1dtoy example, built in temporary directories so that the suite only
# depends on example/1dtoy. Each variant copies the example and rewrites some data files.

# Copy of `example_dir` with `edit!(data_dir)` applied; returns the case directory.
function __toy_variant(edit!::Function)
    dir = mktempdir()
    cp(example_dir, dir; force = true)
    rm(joinpath(dir, "data", "SDDP.log"); force = true)
    edit!(joinpath(dir, "data"))
    return dir
end

const TOY_NODES = 1:4
# Hours of each 1dtoy node (Jan-Apr 2024)
const TOY_NODE_HOURS = Dict(1 => 744.0, 2 => 696.0, 3 => 744.0, 4 => 720.0)

function __write_load(data_dir, rows)
    has_block = any(r -> length(r) == 4, rows)
    header = has_block ? "bus_id ,node_id ,value ,block\n" : "bus_id ,node_id ,value\n"
    body = join(
        [
            has_block ? "$(r[1]) ,$(r[2]) ,$(r[3]) ,$(r[4])" : "$(r[1]) ,$(r[2]) ,$(r[3])"
            for r in rows
        ],
        "\n",
    )
    return write(joinpath(data_dir, "load.csv"), header * body * "\n")
end

# Scenarios file of the 1dtoy with the given `stage_blocks` JSON object (or none).
function __write_scenarios(data_dir; stage_blocks = "", process = "Naive")
    blocks = isempty(stage_blocks) ? "" : ",\n  \"stage_blocks\": $stage_blocks"
    return write(
        joinpath(data_dir, "scenarios.jsonc"),
        """
        {
          "seed": 42,
          "initial_season": 1,
          "branchings": 10,
          "graph": { "params": { "file": "graph.jsonc" } },
          "inflow": {
            "stochastic_process": {
              "kind": "$process",
              "params": { "file": "inflow_scenarios.jsonc" }
            }
          },
          "load": { "kind": "DeterministicLoad", "params": { "file": "load.csv" } }$blocks
        }
        """,
    )
end

function __blocks_json(defs_per_stage::Dict{Int,Tuple{String,Vector{Pair{String,Float64}}}})
    stages = map(sort(collect(keys(defs_per_stage)))) do stage
        mode, defs = defs_per_stage[stage]
        d = join(["{ \"name\": \"$n\", \"duration_hours\": $h }" for (n, h) in defs], ", ")
        "\"$stage\": { \"mode\": \"$mode\", \"definitions\": [ $d ] }"
    end
    return "{ " * join(stages, ", ") * " }"
end

"""
Two buses: the 1dtoy bus (load 75) and a bus without generation (load `load2`), linked
by line 1 (bus 1 -> bus 2) with the given capacity and exchange penalty.
"""
function __two_bus_toy(; load2 = 20.0, capacity = 30.0, penalty = 0.1)
    return __toy_variant() do data
        write(
            joinpath(data, "buses.csv"),
            "id ,name ,deficit_cost\n 1 ,\"B1\" ,50.0\n 2 ,\"B2\" ,50.0\n",
        )
        write(
            joinpath(data, "lines.csv"),
            "id ,name ,source_bus_id ,target_bus_id ,capacity ,exchange_penalty\n" *
            " 1 ,\"L12\" ,1 ,2 ,$capacity ,$penalty\n",
        )
        __write_load(
            data,
            vcat([(1, n, 75.0) for n in TOY_NODES], [(2, n, load2) for n in TOY_NODES]),
        )
    end
end

# Loads of the three parallel blocks used by `__blocks_toy`
const TOY_BLOCK_LOADS = Dict("peak" => 90.0, "shoulder" => 75.0, "offpeak" => 65.0)

"""
Three parallel load blocks (peak, shoulder, offpeak = 1:2:3 of the stage) in every stage,
each with its own load.
"""
function __blocks_toy()
    return __toy_variant() do data
        defs = Dict(
            n => ("parallel", ["peak" => h / 6, "shoulder" => 2h / 6, "offpeak" => 3h / 6])
            for (n, h) in TOY_NODE_HOURS
        )
        __write_scenarios(data; stage_blocks = __blocks_json(defs))
        __write_load(
            data,
            [
                (1, n, TOY_BLOCK_LOADS[b], b) for n in TOY_NODES for
                b in keys(TOY_BLOCK_LOADS)
            ],
        )
    end
end

"""
A different block structure per stage: 3 parallel, 2 parallel, 2 chronological and
3 chronological blocks. `block_loads = true` gives each block its own load (with the
block names of its stage); otherwise the load has no `block` column.
"""
function __per_stage_blocks_toy(; block_loads = true)
    defs = Dict(
        1 => ("parallel", ["peak" => 248.0, "shoulder" => 248.0, "offpeak" => 248.0]),
        2 => ("parallel", ["day" => 348.0, "night" => 348.0]),
        3 => ("chronological", ["first" => 372.0, "second" => 372.0]),
        4 => (
            "chronological",
            ["morning" => 240.0, "afternoon" => 240.0, "evening" => 240.0],
        ),
    )
    return __toy_variant() do data
        __write_scenarios(data; stage_blocks = __blocks_json(defs))
        if block_loads
            rows = [
                (1, n, 60.0 + 10.0 * k, name) for (n, (_, ds)) in defs for
                (k, (name, _)) in enumerate(ds)
            ]
            __write_load(data, rows)
        end
    end
end

"""
Inflow given by a periodic AutoRegressive process with `seasons` seasons (4 by default)
instead of the 1dtoy Naive LogNormal marginals. `coefficients(s)` gives the AR
coefficients of season `s` (lag 1 with 0.6 by default; a longer vector raises the order
of that season), and there is one initial value per lag of the highest order.
"""
function __ar_toy(; seasons = 4, coefficients = s -> [0.6])
    max_lag = maximum(length(coefficients(s)) for s in 1:seasons)
    return __toy_variant() do data
        __write_scenarios(data; process = "AutoRegressive")
        models = join(
            [
                """{ "season": $s, "coefficients": $(coefficients(s)),
                     "residual_variance": 0.64, "scale_parameters": [40.0, 8.0] }""" for
                s in 1:seasons
            ],
            ", ",
        )
        copulas = join(
            [
                "{ \"season\": $s, \"kind\": \"GaussianCopula\", \"parameters\": [[1.0]] }"
                for s in 1:seasons
            ],
            ", ",
        )
        write(
            joinpath(data, "inflow_scenarios.jsonc"),
            """
            {
              "marginal_models": [
                { "id": 1, "initial_values": $(fill(40.0, max_lag)), "models": [ $models ] }
              ],
              "copulas": [ $copulas ]
            }
            """,
        )
    end
end
