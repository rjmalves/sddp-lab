# Block configuration for inner load blocks within a stage
#
# Two modes are supported:
#   :parallel       - single water balance per hydro with block-weight aggregation
#   :chronological  - per-block water balances with intermediate storage variables

"""
    Block

A single inner load block within a stage, defined by its name and duration.

Blocks allow the model to capture within-stage variation in load and generation
profiles. A stage can be divided into multiple blocks (e.g., peak, off-peak)
to represent different operating conditions.

# Fields

  - `name`: Identifier string for the block (e.g., `"peak"`, `"offpeak"`).
  - `duration_hours`: Duration of the block in hours.

See also: [`BlockConfig`](@ref), [`has_blocks`](@ref)
"""
struct Block
    name::String
    duration_hours::Float64
end

"""
    BlockConfig

Configuration for inner load blocks within a stage.

Specifies how a stage is divided into sub-periods. When no blocks are
configured, the stage is treated as a single uniform period.

# Fields

  - `mode`: Dispatch mode, either `:parallel` (single water balance shared
    across blocks) or `:chronological` (sequential water balances with
    intermediate storage).
  - `blocks`: Vector of [`Block`](@ref) objects defining the sub-periods.
    Empty when no explicit blocks are configured.

See also: [`Block`](@ref), [`has_blocks`](@ref), [`num_blocks`](@ref),
[`get_block_names`](@ref), [`get_block_durations`](@ref)
"""
struct BlockConfig
    mode::Symbol
    blocks::Vector{Block}
end

function default_block_config()::BlockConfig
    return BlockConfig(:parallel, Block[])
end

"""
    has_blocks(bc::BlockConfig) -> Bool

Return true if the user explicitly configured blocks (non-empty blocks vector).
"""
function has_blocks(bc::BlockConfig)::Bool
    return !isempty(bc.blocks)
end

"""
    num_blocks(bc::BlockConfig) -> Int

Return the number of blocks. Returns 1 when no explicit blocks are configured.
"""
function num_blocks(bc::BlockConfig)::Int
    return has_blocks(bc) ? length(bc.blocks) : 1
end

"""
    get_block_names(bc::BlockConfig) -> Vector{String}

Return block names. Returns ["1"] when no explicit blocks are configured.
"""
function get_block_names(bc::BlockConfig)::Vector{String}
    return has_blocks(bc) ? [b.name for b in bc.blocks] : ["1"]
end

"""
    get_block_durations(bc::BlockConfig, tau::Float64) -> Vector{Float64}

Return per-block durations in hours. When no explicit blocks are configured,
returns [tau] (the full stage duration).
"""
function get_block_durations(bc::BlockConfig, tau::Float64)::Vector{Float64}
    return has_blocks(bc) ? [b.duration_hours for b in bc.blocks] : [tau]
end

"""
    get_block_weights(tau_k::Vector{Float64}) -> Vector{Float64}

Compute block weights w_k = tau_k / sum(tau_k).
"""
function get_block_weights(tau_k::Vector{Float64})::Vector{Float64}
    total = sum(tau_k)
    return total > 0.0 ? tau_k ./ total : ones(length(tau_k)) ./ length(tau_k)
end

# --- Block config parsing ---

const VALID_BLOCK_MODES = Set(["parallel", "chronological"])

"""
    BlockConfig(d::Dict{String,Any}) -> BlockConfig

Construct a BlockConfig from a dictionary (the `"blocks"` key in scenarios JSON).
Throws on the first invalid field.
"""
function BlockConfig(d::Dict{String,Any})
    label = "Blocks config"
    assert_keys(d, ["mode", "definitions"]; label)
    mode = d["mode"]
    mode isa String || error("$label - 'mode' must be a String, got $(typeof(mode))")
    mode in VALID_BLOCK_MODES ||
        error("$label - 'mode' must be 'parallel' or 'chronological', got '$mode'")
    defs = d["definitions"]
    defs isa Vector || error("$label - 'definitions' must be a Vector")
    isempty(defs) && error("$label - 'definitions' must have at least one block")
    names = Set{String}()
    blocks = Block[]
    for (i, def) in enumerate(defs)
        def_label = "$label - Block definition $i"
        def isa Dict || error("$def_label must be a Dict")
        get(def, "name", nothing) isa String ||
            error("$def_label missing or invalid 'name'")
        def["name"] in names && error("$def_label has duplicate name '$(def["name"])'")
        push!(names, def["name"])
        get(def, "duration_hours", nothing) isa Real ||
            error("$def_label missing or invalid 'duration_hours'")
        def["duration_hours"] > 0 || error(
            "$def_label 'duration_hours' must be positive, got $(def["duration_hours"])"
        )
        push!(blocks, Block(def["name"], Float64(def["duration_hours"])))
    end
    return BlockConfig(Symbol(mode), blocks)
end
