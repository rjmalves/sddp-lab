import SDDPlab: Tasks
using SDDP: SDDP

# Conversions from lab task settings to their SDDP.jl / IO counterparts.

@testset "tasks-generators" begin
    @testset "parallel-scheme" begin
        e = CompositeException()
        serial = Tasks.Serial(Dict{String,Any}(), e)
        asynchronous = Tasks.Asynchronous(Dict{String,Any}(), e)
        @test serial isa Tasks.Serial
        @test asynchronous isa Tasks.Asynchronous
        @test Tasks.generate_parallel_scheme(serial) isa SDDP.Serial
        # Only the object is generated; no worker processes are started
        @test Tasks.generate_parallel_scheme(asynchronous) isa SDDP.Asynchronous
        @test length(e) == 0
    end

    @testset "results-formats" begin
        e = CompositeException()
        # Each kind dispatches to its own format through the lab's kind factory
        results = Tasks.TaskResults(
            _create_result_dict_taskdata(; format = "CSVFormat"), e
        )
        @test results.format isa Tasks.CSVFormat
        results = Tasks.TaskResults(
            _create_result_dict_taskdata(; format = "ParquetFormat"), e
        )
        @test results.format isa Tasks.ParquetFormat

        any_format = Tasks.AnyFormat(Dict{String,Any}(), e)
        @test Tasks.get_extension(any_format) == ""
        @test Tasks.get_reader(any_format)("path", e) === nothing
        @test Tasks.get_writer(any_format)("path", nothing) === nothing

        csv_format = Tasks.CSVFormat(Dict{String,Any}(), e)
        parquet_format = Tasks.ParquetFormat(Dict{String,Any}(), e)
        @test Tasks.get_extension(csv_format) == ".csv"
        @test Tasks.get_extension(parquet_format) == ".parquet"

        # Readers share the (path, errors) signature used when loading a policy
        for f in [csv_format, parquet_format]
            missing_file = joinpath(mktempdir(), "missing" * Tasks.get_extension(f))
            e_missing = CompositeException()
            @test Tasks.get_reader(f)(missing_file, e_missing) === nothing
            @test length(e_missing) == 1
        end
        @test length(e) == 0
    end

    @testset "inputs-artifact" begin
        a = Tasks.InputsArtifact(".", SDDPlab.Core.InputModule[], nothing)
        @test Tasks.get_task_output_path(a) == ""
        @test Tasks.should_write_results(a) == false
        @test Tasks.save_task(a) == false
    end
end
