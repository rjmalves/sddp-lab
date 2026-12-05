import SDDPlab: Inputs
import SDDPlab: Scenarios
import SDDPlab: System
import SDDPlab: Utils

using JSON

# Copulas 1.0.1 rejects d=1 copulas ("a public copula requires dimension d >= 2"), so the
# 1-hydro example inflow cannot build here (pre-existing): the file-backed fixtures use the
# example inflow derived as 2 hydros (duplicated marginal model, identity copulas).
function __inputsdata_write_derived_inflow(dir::String)
    params = Utils.read_jsonc(joinpath(example_data_dir, "inflow_scenarios.jsonc"))
    second = deepcopy(params["marginal_models"][1])
    second["id"] = 2
    push!(params["marginal_models"], second)
    for copula in params["copulas"]
        copula["parameters"] = [[1.0, 0.0], [0.0, 1.0]]
    end
    write(joinpath(dir, "inflow_scenarios.jsonc"), JSON.json(params))
    return nothing
end

INPUTS_MAIN = Utils.read_jsonc(joinpath(example_dir, "main.jsonc"))

@testset "inputs-inputsdata" begin
    @testset "inputsdata-valid" begin
        mktempdir() do root
            cp(example_data_dir, joinpath(root, "data"))
            __inputsdata_write_derived_inflow(joinpath(root, "data"))
            before = pwd()
            inputs = cd(root) do
                Inputs.InputsData(deepcopy(INPUTS_MAIN["inputs"]))
            end
            @test inputs isa Inputs.InputsData
            @test Inputs.get_path(inputs) == "data"
            files = Inputs.get_files(inputs)
            @test files[1] isa Scenarios.ScenariosData
            @test files[2] isa System.SystemData
            @test length(files) == 2
            @test pwd() == before
        end
    end

    @testset "inputsdata-missing-path-directory" begin
        d = deepcopy(INPUTS_MAIN["inputs"])
        d["path"] = "nonexistent"
        @test_throws r"nonexistent not found!" Inputs.InputsData(d)
    end

    @testset "inputsdata-missing-path-key" begin
        d = deepcopy(INPUTS_MAIN["inputs"])
        delete!(d, "path")
        @test_throws r"inputs - key 'path' not found" Inputs.InputsData(d)
    end

    @testset "inputsdata-missing-files-key" begin
        d = deepcopy(INPUTS_MAIN["inputs"])
        delete!(d, "files")
        @test_throws r"inputs - key 'files' not found" Inputs.InputsData(d)
    end

    @testset "inputsdata-invalid-files-type" begin
        d = deepcopy(INPUTS_MAIN["inputs"])
        d["files"] = "scenarios.jsonc"
        @test_throws r"inputs - Key 'files' .* can't be converted" Inputs.InputsData(d)
    end

    @testset "inputsdata-missing-files-system" begin
        d = deepcopy(INPUTS_MAIN["inputs"])
        delete!(d["files"], "system")
        @test_throws r"files - key 'system' not found" Inputs.InputsData(d)
    end

    @testset "inputsdata-missing-files-scenarios" begin
        d = deepcopy(INPUTS_MAIN["inputs"])
        delete!(d["files"], "scenarios")
        @test_throws r"files - key 'scenarios' not found" Inputs.InputsData(d)
    end

    @testset "inputsdata-cwd-restored-after-throw" begin
        mktempdir() do dir
            for f in ("scenarios.jsonc", "graph.jsonc", "load.csv")
                cp(joinpath(example_data_dir, f), joinpath(dir, f))
            end
            __inputsdata_write_derived_inflow(dir)
            d = Dict{String,Any}(
                "path" => dir,
                "files" => Dict{String,Any}(
                    "scenarios" => "scenarios.jsonc", "system" => "system.jsonc"
                ),
            )
            before = pwd()
            @test_throws r"system.jsonc not found!" Inputs.InputsData(d)
            @test pwd() == before
        end
    end
end
