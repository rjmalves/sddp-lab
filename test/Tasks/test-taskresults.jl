import SDDPlab: Tasks

DICT = convert(
    Dict{String,Any},
    Dict(
        "path" => ".",
        "save" => true,
        "format" => Dict("kind" => "AnyFormat", "params" => Dict()),
    ),
)

@testset "tasks-taskresults" begin
    @testset "taskresults-valid" begin
        d, e = __renew(DICT)
        r = Tasks.TaskResults(d, e)
        @test typeof(r) === Tasks.TaskResults
        @test length(e) == 0
        @test (r.path, r.save) == (".", true)
        @test r.format isa Tasks.AnyFormat
    end

    # TODO - currently the 'path' key is not being validated
    # @testset "results-invalid-path" begin
    #     d, e = __renew(DICT)
    #     d = __modif_key(d, "path", "/notexistent")
    #     @test Tasks.Results(d, e) === nothing
    # end

    # TODO - currently the 'save' key is not being validated
    # @testset "results-invalid-save" begin
    #     d, e = __renew(DICT)
    #     d = __modif_key(d, "save", 0)
    #     @test Tasks.Results(d, e) === nothing
    # end
end