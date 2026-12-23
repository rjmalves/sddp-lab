using Test
using SDDPlab

include("utils.jl")

const example_dir = normpath(joinpath(@__DIR__, "..", "example", "1dtoy"))
const example_data_dir = joinpath(example_dir, "data")

test_files = __list_test_files(@__DIR__)

filter_pattern = get(ENV, "TEST_FILTER", "")
if !isempty(filter_pattern)
    test_files = filter(f -> occursin(filter_pattern, f), test_files)
    @info "TEST_FILTER=\"$filter_pattern\" — running $(length(test_files)) test files"
end

# Each test file runs in its own module, so globals (fixture dicts, helpers, consts)
# defined in one file cannot leak into or be overwritten by another file.
function __include_isolated(tf::String)
    m = Module(Symbol(relpath(tf, @__DIR__)))
    Core.eval(m, :(using Test, SDDPlab))
    Core.eval(m, :(const example_dir = $example_dir))
    Core.eval(m, :(const example_data_dir = $example_data_dir))
    for helper in ("utils.jl", "variants.jl", "physics.jl")
        Base.include(m, joinpath(@__DIR__, helper))
    end
    return Base.include(m, tf)
end

# One testset per file: an error at the top level of a file is recorded in that file's
# testset and does not stop the files after it.
@testset "SDDPlab" verbose = true begin
    for tf in test_files
        @testset "$(relpath(tf, @__DIR__))" begin
            __include_isolated(tf)
        end
    end
end
