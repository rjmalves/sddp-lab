const _VALID_CONFIG_NAME_RE = r"^[a-zA-Z0-9_-]+$"

"""
    read_experiment_config(path) -> ExperimentConfig

Parse and validate an `experiment.jsonc` file located at `path`.

Required top-level keys: `"base_study"`, `"configurations"`.
Optional key: `"output_dir"` (default: `"results"` relative to the jsonc file's directory),
`"overwrite"` (default: `false`).

Config names must match `^[a-zA-Z0-9_-]+\$` (alphanumeric, underscore, hyphen).

Throws an `ErrorException` describing the first invalid entry.

# Example

```julia
cfg = read_experiment_config("/path/to/experiment.jsonc")
```
"""
function read_experiment_config(path::String)::ExperimentConfig
    abs_path = abspath(path)
    experiment_dir = dirname(abs_path)

    d = read_jsonc(abs_path)

    haskey(d, "base_study") ||
        error("experiment.jsonc is missing required key \"base_study\"")
    haskey(d, "configurations") ||
        error("experiment.jsonc is missing required key \"configurations\"")

    raw_base = d["base_study"]
    raw_base isa String || error("\"base_study\" must be a String, got $(typeof(raw_base))")

    base_study_path =
        isabspath(raw_base) ? raw_base : normpath(joinpath(experiment_dir, raw_base))

    isdir(base_study_path) || error("base_study directory not found: \"$base_study_path\"")
    isfile(joinpath(base_study_path, "main.jsonc")) ||
        error("base_study directory \"$base_study_path\" does not contain a main.jsonc")

    raw_output = get(d, "output_dir", "results")
    raw_output isa String ||
        error("\"output_dir\" must be a String, got $(typeof(raw_output))")
    output_dir =
        isabspath(raw_output) ? raw_output : normpath(joinpath(experiment_dir, raw_output))

    overwrite = get(d, "overwrite", false)
    overwrite isa Bool || error("\"overwrite\" must be a Bool, got $(typeof(overwrite))")

    raw_configs = d["configurations"]
    raw_configs isa Dict ||
        error("\"configurations\" must be a Dict, got $(typeof(raw_configs))")

    configurations = Vector{Tuple{String,Dict{String,Any}}}()

    for (name, overrides) in raw_configs
        occursin(_VALID_CONFIG_NAME_RE, name) || error(
            "Invalid configuration name \"$name\": names must match " *
            "^[a-zA-Z0-9_-]+\$ (alphanumeric, underscore, hyphen only)",
        )

        overrides isa Dict ||
            error("Configuration \"$name\" must be a Dict, got $(typeof(overrides))")

        push!(configurations, (name, convert(Dict{String,Any}, overrides)))
    end

    return ExperimentConfig(base_study_path, output_dir, configurations, overwrite)
end
