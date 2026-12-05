using SDDPlab: SDDPlab
using JSON
using Suppressor

# Copulas 1.0.1 rejects d=1 copulas ("a public copula requires dimension d >= 2"), so the
# 1-hydro example cannot build here (pre-existing): the studies below are read from a copy
# of the example derived as 2 hydros (second hydro, duplicated marginal model, identity
# copulas).
function __study_write_derived(root::String)
    data = joinpath(root, "data")
    cp(example_data_dir, data)
    cp(joinpath(example_dir, "main.jsonc"), joinpath(root, "main.jsonc"))
    params = SDDPlab.Utils.read_jsonc(joinpath(data, "inflow_scenarios.jsonc"))
    second = deepcopy(params["marginal_models"][1])
    second["id"] = 2
    push!(params["marginal_models"], second)
    for copula in params["copulas"]
        copula["parameters"] = [[1.0, 0.0], [0.0, 1.0]]
    end
    write(joinpath(data, "inflow_scenarios.jsonc"), JSON.json(params))
    hydros = joinpath(data, "hydros.csv")
    lines = readlines(hydros)
    push!(lines, "2,\"UHE2\",-,1,1.0,83.2222,0.0,100.0,0.0,60.0,1")
    write(hydros, join(lines, "\n") * "\n")
    return nothing
end

STUDY_MAIN = SDDPlab.Utils.read_jsonc(joinpath(example_dir, "main.jsonc"))

@testset "study" begin
    @testset "study-sddp-read" begin
        mktempdir() do root
            __study_write_derived(root)
            study = SDDPlab.read_study(root)
            @test study isa SDDPlab.Study
        end
    end
    @testset "study-sddp-build" begin
        using HiGHS
        mktempdir() do root
            __study_write_derived(root)
            study = SDDPlab.read_study(root)
            model = @suppress SDDPlab.build(study, HiGHS.Optimizer)
            @test study isa SDDPlab.Study
        end
    end
    @testset "study-sddp-train" begin
        using HiGHS
        mktempdir() do root
            __study_write_derived(root)
            study = SDDPlab.read_study(root)
            @suppress begin
                model = SDDPlab.build(study, HiGHS.Optimizer)
                artifact = SDDPlab.train(study, model)
            end
            @test study isa SDDPlab.Study
        end
    end
    @testset "study-sddp-save-policy" begin
        using HiGHS
        mktempdir() do root
            __study_write_derived(root)
            study = SDDPlab.read_study(root)
            @suppress begin
                model = SDDPlab.build(study, HiGHS.Optimizer)
                artifact = SDDPlab.train(study, model)
                SDDPlab.save_policy(study, artifact, ".", SDDPlab.ParquetFormat())
            end
            @test study isa SDDPlab.Study
        end
    end
    @testset "study-sddp-load-policy" begin
        using HiGHS
        mktempdir() do root
            __study_write_derived(root)
            study = SDDPlab.read_study(root)
            @suppress begin
                model = SDDPlab.build(study, HiGHS.Optimizer)
                SDDPlab.load_policy(study, model, ".", SDDPlab.ParquetFormat())
            end
            @test study isa SDDPlab.Study
        end
    end
    @testset "study-sddp-simulate" begin
        using HiGHS
        mktempdir() do root
            __study_write_derived(root)
            study = SDDPlab.read_study(root)
            @suppress begin
                model = SDDPlab.build(study, HiGHS.Optimizer)
                SDDPlab.train(study, model)
                artifact = SDDPlab.simulate(study, model)
            end
            @test study isa SDDPlab.Study
        end
    end
    @testset "study-sddp-save-simulation" begin
        using HiGHS
        mktempdir() do root
            __study_write_derived(root)
            study = SDDPlab.read_study(root)
            @suppress begin
                model = SDDPlab.build(study, HiGHS.Optimizer)
                SDDPlab.train(study, model)
                artifact = SDDPlab.simulate(study, model)
                SDDPlab.save_simulation(study, artifact, ".", SDDPlab.ParquetFormat())
            end
            @test study isa SDDPlab.Study
        end
    end

    @testset "study-read-nonexistent-directory" begin
        @test_throws r"no such file or directory" SDDPlab.read_study(
            "/nonexistent/path/to/study"
        )
    end

    @testset "study-read-missing-engine-key" begin
        mktempdir() do root
            d = deepcopy(STUDY_MAIN)
            delete!(d, "engine")
            write(joinpath(root, "main.jsonc"), JSON.json(d))
            @test_throws r"Study - key 'engine' not found" SDDPlab.read_study(root)
        end
    end

    @testset "study-read-invalid-inputs-type" begin
        mktempdir() do root
            d = deepcopy(STUDY_MAIN)
            d["inputs"] = "data"
            write(joinpath(root, "main.jsonc"), JSON.json(d))
            @test_throws r"Study - Key 'inputs' .* can't be converted" SDDPlab.read_study(
                root
            )
        end
    end

    @testset "study-read-invalid-bus-restores-pwd" begin
        mktempdir() do root
            __study_write_derived(root)
            buses = joinpath(root, "data", "buses.csv")
            write(buses, replace(read(buses, String), "50.0" => "-50.0"))
            before = pwd()
            @test_throws r"Bus \d+ - " SDDPlab.read_study(root)
            @test pwd() == before
        end
    end
end
