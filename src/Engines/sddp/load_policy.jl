function Lab.load_policy(model::SDDPModel, path::String, format::TaskResultsFormat)
    filename = joinpath(path, POLICY_CUTS_OUTPUT_FILENAME * get_extension(format))
    @info "Reading cuts from $(filename)"
    isfile(filename) || throw(ArgumentError("Policy file $(filename) not found"))
    __load_external_cuts!(model.policy_graph, __read_cuts(filename, format))
    return true
end

# HELPERS -------------------------------------------------------------------------------------

# `CSV.read` (the CSVFormat reader) requires a sink argument, so CSV is read explicitly.
__read_cuts(filename::String, ::CSVFormat)::DataFrame = DataFrame(CSV.File(filename))
function __read_cuts(filename::String, format::TaskResultsFormat)::DataFrame
    return DataFrame(get_reader(format)(filename))
end

function __add_cuts_from_stage!(
    cutdata::Vector{Dict{String,Any}}, cuts::DataFrame, node::Int64
)
    stage_cuts = filter(row -> row["stage"] == node, cuts)
    cut_indexes = Int64.(unique(stage_cuts[!, "cut_index"]))
    nodedata = Dict{String,Any}(
        "risk_set_cuts" => [], "node" => string(node), "multi_cuts" => []
    )
    single_cuts = Dict{String,Any}[]
    for cut_index in cut_indexes
        cut_rows = filter(row -> row["cut_index"] == cut_index, stage_cuts)
        intercept = 0.0
        states = Dict{String,Float64}()
        coefficients = Dict{String,Float64}()
        for cut_coef in eachrow(cut_rows)
            if (cut_coef["state_variable_name"] == POLICY_CUTS_OUTPUT_INTERCEPT_NAME)
                intercept += cut_coef["state"]
            else
                key = "$(cut_coef["state_variable_name"])[$(cut_coef["state_variable_id"])]"
                push!(states, key => cut_coef["state"])
                push!(coefficients, key => cut_coef["coefficient"])
            end
        end
        push!(
            single_cuts,
            Dict{String,Any}(
                "state" => states, "intercept" => intercept, "coefficients" => coefficients
            ),
        )
    end
    nodedata["single_cuts"] = single_cuts
    return push!(cutdata, nodedata)
end

function __load_external_cuts!(policy_graph::SDDP.PolicyGraph, cuts::DataFrame)
    jsondata = Dict{String,Any}[]
    stages = Int64.(unique(cuts[!, "stage"]))
    for stage in stages
        __add_cuts_from_stage!(jsondata, cuts, stage)
    end
    # Adds for the last node
    __add_cuts_from_stage!(jsondata, cuts, maximum(stages) + 1)
    # Writes and reads json
    # Unique temporary file: a fixed path would be shared by concurrent processes
    jsonpath, io = mktemp()
    try
        JSON.print(io, jsondata)
        close(io)
        return SDDP.read_cuts_from_file(policy_graph, jsonpath)
    finally
        close(io)
        rm(jsonpath; force = true)
    end
end
