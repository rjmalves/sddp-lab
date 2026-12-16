import SDDPlab: Inputs
using GLPK
using JSON: JSON

@testset "inputs-entrypoint" begin
    @testset "entrypoint-valid" begin
        __with_case_dir(example_dir) do
            e = CompositeException()
            entrypoint = Inputs.Entrypoint("main.jsonc", GLPK.Optimizer, e)
            @test entrypoint isa Inputs.Entrypoint
            @test length(e) == 0
            @test Inputs.get_path(entrypoint) == "data"
            @test Inputs.get_optimizer(entrypoint) === GLPK.Optimizer
            kinds = map(typeof, Inputs.get_files(entrypoint))
            @test SDDPlab.Tasks.TasksData in kinds
            @test SDDPlab.System.SystemData in kinds
            @test SDDPlab.Scenarios.ScenariosData in kinds
        end
    end

    @testset "entrypoint-invalid-optimizer" begin
        __with_case_dir(example_dir) do
            e = CompositeException()
            @test Inputs.Entrypoint("main.jsonc", "not an optimizer", e) === nothing
            @test length(e) > 0
        end
    end

    @testset "entrypoint-missing-file" begin
        e = CompositeException()
        @test Inputs.Entrypoint(joinpath(mktempdir(), "main.jsonc"), GLPK.Optimizer, e) ===
            nothing
        @test length(e) > 0
    end

    # Broken copies of the 1dtoy case: each one has a single defect in the
    # inputs, which must be reported with its own message. The lab changes
    # into the data directory while reading, so it must also always return to
    # the original working directory, even on failure.
    function __entrypoint_with(edit!::Function)
        case_dir = __setup_1dtoy_case(; tasks = [_fast_policy_task()])
        main_path = joinpath(case_dir, "main.jsonc")
        main = SDDPlab.Utils.read_jsonc(main_path, CompositeException())
        edit!(main, case_dir)
        open(io -> JSON.print(io, main), main_path, "w")
        return __with_case_dir(case_dir) do
            e = CompositeException()
            before = pwd()
            entrypoint = Inputs.Entrypoint("main.jsonc", GLPK.Optimizer, e)
            @test pwd() == before
            return entrypoint, e
        end
    end

    @testset "entrypoint-missing-files-key" begin
        entrypoint, e = __entrypoint_with((m, _) -> delete!(m["inputs"], "files"))
        @test entrypoint === nothing
        @test __has_error(e, "Key 'files' not found")
    end

    @testset "entrypoint-missing-system-file" begin
        entrypoint, e = __entrypoint_with(
            (m, _) -> delete!(m["inputs"]["files"], "system")
        )
        @test entrypoint === nothing
        @test __has_error(e, "Key 'system' not found")
    end

    @testset "entrypoint-nonexistent-data-dir" begin
        entrypoint, e = __entrypoint_with((m, _) -> m["inputs"]["path"] = "no-such-dir")
        @test entrypoint === nothing
        @test __has_error(e, "no-such-dir not found")
    end

    @testset "entrypoint-invalid-data-content" begin
        # a valid file whose content breaks a system rule: negative thermal cost
        entrypoint, e = __entrypoint_with() do _, case_dir
            path = joinpath(case_dir, "data", "thermals.csv")
            lines = readlines(path)
            lines[2] = replace(lines[2], r",\s*5\.0\s*$" => ",-5.0")
            write(path, join(lines, "\n"))
        end
        @test entrypoint === nothing
        @test __has_error(e, "Thermal 1 - cost (-5.0) must be non-negative")
    end

    @testset "entrypoint-missing-inputs-key" begin
        filename = joinpath(mktempdir(), "main.jsonc")
        write(filename, "{\"other\": {}}")
        e = CompositeException()
        @test Inputs.Entrypoint(filename, GLPK.Optimizer, e) === nothing
        @test length(e) > 0
    end
end
