using Test
using SDDPlab

include("utils.jl")

example_dir = normpath(joinpath(@__DIR__, "..", "example", "1dtoy"))
example_data_dir = joinpath(example_dir, "data")


test_files = __list_test_files(@__DIR__)

# Each test file runs in its own module, so globals such as `DICT` or `BUSES`
# never leak from one file into another and the run order does not matter.
function __include_isolated(tf::String)
    m = Module(Symbol(relpath(tf, @__DIR__)))
    Core.eval(m, :(using Test, SDDPlab))
    Core.eval(m, :(example_dir = $example_dir; example_data_dir = $example_data_dir))
    Base.include(m, joinpath(@__DIR__, "utils.jl"))
    Base.include(m, joinpath(@__DIR__, "fixtures.jl"))
    Base.include(m, tf)
    return nothing
end

@testset "SDDPlab" begin
    for tf in test_files
        __include_isolated(tf)
    end
end
