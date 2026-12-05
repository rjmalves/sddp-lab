import SDDPlab: Engines

using SDDP: SDDP

INSAMPLE_MC_DICT = Dict{String,Any}("max_depth" => 12, "terminate_on_dummy_leaf" => false)
PSR_SAMPLING_DICT = Dict{String,Any}("num_samples" => 100)
DEFAULT_SAMPLING_DICT = Dict{String,Any}()
SAMPLING_SIMULATION_DICT = Dict{String,Any}(
    "num_simulated_series" => 100,
    "parallel_scheme" =>
        Dict{String,Any}("kind" => "Serial", "params" => Dict{String,Any}()),
)

SAMPLING_POLICY_DICT = Dict{String,Any}(
    "convergence" => Dict{String,Any}(
        "min_iterations" => 10,
        "max_iterations" => 128,
        "stopping_criteria" => Dict{String,Any}(
            "kind" => "IterationLimit",
            "params" => Dict{String,Any}("num_iterations" => 128),
        ),
    ),
    "risk_measure" =>
        Dict{String,Any}("kind" => "Expectation", "params" => Dict{String,Any}()),
    "parallel_scheme" =>
        Dict{String,Any}("kind" => "Serial", "params" => Dict{String,Any}()),
)

@testset "engines-sddp-sampling-schemes" begin
    @testset "default-sampling-valid" begin
        @test Engines.DefaultSampling(deepcopy(DEFAULT_SAMPLING_DICT)) isa
            Engines.DefaultSampling
    end

    @testset "insample-mc-valid" begin
        result = Engines.InSampleMC(deepcopy(INSAMPLE_MC_DICT))
        @test result isa Engines.InSampleMC
        @test result.max_depth == 12
        @test result.terminate_on_dummy_leaf == false
    end

    @testset "insample-mc-invalid-max-depth-zero" begin
        d = deepcopy(INSAMPLE_MC_DICT)
        d["max_depth"] = 0
        @test_throws r"InSampleMC - max_depth \(0\) must be positive" Engines.InSampleMC(d)
    end

    @testset "insample-mc-invalid-max-depth-negative" begin
        d = deepcopy(INSAMPLE_MC_DICT)
        d["max_depth"] = -5
        @test_throws r"InSampleMC - max_depth \(-5\) must be positive" Engines.InSampleMC(d)
    end

    @testset "insample-mc-missing-max-depth" begin
        d = deepcopy(INSAMPLE_MC_DICT)
        delete!(d, "max_depth")
        @test_throws r"InSampleMC - key 'max_depth' not found" Engines.InSampleMC(d)
    end

    @testset "insample-mc-missing-terminate-on-dummy-leaf" begin
        d = deepcopy(INSAMPLE_MC_DICT)
        delete!(d, "terminate_on_dummy_leaf")
        @test_throws r"InSampleMC - key 'terminate_on_dummy_leaf' not found" Engines.InSampleMC(
            d
        )
    end

    @testset "psr-sampling-valid" begin
        result = Engines.PSRSampling(deepcopy(PSR_SAMPLING_DICT))
        @test result isa Engines.PSRSampling
        @test result.num_samples == 100
    end

    @testset "psr-sampling-invalid-num-samples-zero" begin
        d = deepcopy(PSR_SAMPLING_DICT)
        d["num_samples"] = 0
        @test_throws r"PSRSampling - num_samples \(0\) must be positive" Engines.PSRSampling(
            d
        )
    end

    @testset "psr-sampling-invalid-num-samples-negative" begin
        d = deepcopy(PSR_SAMPLING_DICT)
        d["num_samples"] = -10
        @test_throws r"PSRSampling - num_samples \(-10\) must be positive" Engines.PSRSampling(
            d
        )
    end

    @testset "psr-sampling-missing-num-samples" begin
        d = deepcopy(PSR_SAMPLING_DICT)
        delete!(d, "num_samples")
        @test_throws r"PSRSampling - key 'num_samples' not found" Engines.PSRSampling(d)
    end

    @testset "generate-sampling-scheme-default" begin
        scheme = Engines.generate_sampling_scheme(Engines.DefaultSampling())
        @test scheme isa SDDP.AbstractSamplingScheme
        @test typeof(scheme) === SDDP.InSampleMonteCarlo
    end

    @testset "generate-sampling-scheme-default-with-graph-size" begin
        scheme = Engines.generate_sampling_scheme(Engines.DefaultSampling(), 12)
        @test scheme isa SDDP.AbstractSamplingScheme
        @test typeof(scheme) === SDDP.InSampleMonteCarlo
        @test scheme.max_depth == 12
        @test scheme.terminate_on_dummy_leaf == false
    end

    @testset "generate-sampling-scheme-insample-mc" begin
        scheme = Engines.generate_sampling_scheme(Engines.InSampleMC(12, false))
        @test scheme isa SDDP.AbstractSamplingScheme
        @test typeof(scheme) === SDDP.InSampleMonteCarlo
        @test scheme.max_depth == 12
        @test scheme.terminate_on_dummy_leaf == false
    end

    @testset "generate-sampling-scheme-insample-mc-with-graph-size" begin
        scheme = Engines.generate_sampling_scheme(Engines.InSampleMC(5, true), 100)
        @test scheme isa SDDP.AbstractSamplingScheme
        @test typeof(scheme) === SDDP.InSampleMonteCarlo
        @test scheme.max_depth == 5
        @test scheme.terminate_on_dummy_leaf == true
    end

    @testset "generate-sampling-scheme-psr" begin
        scheme = Engines.generate_sampling_scheme(Engines.PSRSampling(100))
        @test scheme isa SDDP.AbstractSamplingScheme
        @test typeof(scheme) <: SDDP.PSRSamplingScheme
    end

    @testset "generate-sampling-scheme-psr-with-graph-size" begin
        scheme = Engines.generate_sampling_scheme(Engines.PSRSampling(50), 12)
        @test scheme isa SDDP.AbstractSamplingScheme
        @test typeof(scheme) <: SDDP.PSRSamplingScheme
    end

    @testset "sampling-scheme-kind-factory-insample-mc" begin
        d = deepcopy(SAMPLING_SIMULATION_DICT)
        d["sampling_scheme"] = Dict{String,Any}(
            "kind" => "InSampleMC",
            "params" =>
                Dict{String,Any}("max_depth" => 12, "terminate_on_dummy_leaf" => false),
        )
        result = Engines.SDDPSimulationTaskDefinition(d)
        @test result isa Engines.SDDPSimulationTaskDefinition
        @test result.sampling_scheme isa Engines.InSampleMC
        @test result.sampling_scheme.max_depth == 12
    end

    @testset "sampling-scheme-kind-factory-psr" begin
        d = deepcopy(SAMPLING_SIMULATION_DICT)
        d["sampling_scheme"] = Dict{String,Any}(
            "kind" => "PSRSampling", "params" => Dict{String,Any}("num_samples" => 50)
        )
        result = Engines.SDDPSimulationTaskDefinition(d)
        @test result.sampling_scheme isa Engines.PSRSampling
        @test result.sampling_scheme.num_samples == 50
    end

    @testset "sampling-scheme-kind-factory-default" begin
        d = deepcopy(SAMPLING_SIMULATION_DICT)
        d["sampling_scheme"] = Dict{String,Any}(
            "kind" => "DefaultSampling", "params" => Dict{String,Any}()
        )
        result = Engines.SDDPSimulationTaskDefinition(d)
        @test result.sampling_scheme isa Engines.DefaultSampling
    end

    @testset "sampling-scheme-backward-compat-simulation" begin
        result = Engines.SDDPSimulationTaskDefinition(deepcopy(SAMPLING_SIMULATION_DICT))
        @test result.sampling_scheme isa Engines.DefaultSampling
    end

    @testset "sampling-scheme-backward-compat-policy" begin
        result = Engines.SDDPPolicyTaskDefinition(deepcopy(SAMPLING_POLICY_DICT))
        @test result isa Engines.SDDPPolicyTaskDefinition
        @test result.sampling_scheme isa Engines.DefaultSampling
    end

    @testset "sampling-scheme-policy-explicit-insample-mc" begin
        d = deepcopy(SAMPLING_POLICY_DICT)
        d["sampling_scheme"] = Dict{String,Any}(
            "kind" => "InSampleMC",
            "params" =>
                Dict{String,Any}("max_depth" => 24, "terminate_on_dummy_leaf" => true),
        )
        result = Engines.SDDPPolicyTaskDefinition(d)
        @test result.sampling_scheme isa Engines.InSampleMC
        @test result.sampling_scheme.max_depth == 24
        @test result.sampling_scheme.terminate_on_dummy_leaf == true
    end

    @testset "sampling-scheme-policy-invalid-kind" begin
        d = deepcopy(SAMPLING_POLICY_DICT)
        d["sampling_scheme"] = Dict{String,Any}(
            "kind" => "NonExistentSampling", "params" => Dict{String,Any}()
        )
        @test_throws r"policy sampling_scheme - Kind \(NonExistentSampling\) not recognized" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "sampling-scheme-policy-wrong-slot-kind" begin
        d = deepcopy(SAMPLING_POLICY_DICT)
        d["sampling_scheme"] = Dict{String,Any}(
            "kind" => "Serial", "params" => Dict{String,Any}()
        )
        @test_throws r"policy sampling_scheme - Kind \(Serial\) is not a" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "sampling-scheme-policy-non-dict-value" begin
        d = deepcopy(SAMPLING_POLICY_DICT)
        d["sampling_scheme"] = 1
        @test_throws r"policy - Key 'sampling_scheme' .* can't be converted" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "sampling-scheme-policy-invalid-params-keep-kind-label" begin
        d = deepcopy(SAMPLING_POLICY_DICT)
        d["sampling_scheme"] = Dict{String,Any}(
            "kind" => "InSampleMC",
            "params" =>
                Dict{String,Any}("max_depth" => 0, "terminate_on_dummy_leaf" => true),
        )
        @test_throws r"InSampleMC - max_depth \(0\) must be positive" Engines.SDDPPolicyTaskDefinition(
            d
        )
    end

    @testset "sampling-scheme-invalid-kind" begin
        d = deepcopy(SAMPLING_SIMULATION_DICT)
        d["sampling_scheme"] = Dict{String,Any}(
            "kind" => "NonExistentSampling", "params" => Dict{String,Any}()
        )
        @test_throws r"simulation sampling_scheme - Kind \(NonExistentSampling\) not recognized" Engines.SDDPSimulationTaskDefinition(
            d
        )
    end

    @testset "sampling-scheme-simulation-wrong-slot-kind" begin
        d = deepcopy(SAMPLING_SIMULATION_DICT)
        d["sampling_scheme"] = Dict{String,Any}(
            "kind" => "Serial", "params" => Dict{String,Any}()
        )
        @test_throws r"simulation sampling_scheme - Kind \(Serial\) is not a" Engines.SDDPSimulationTaskDefinition(
            d
        )
    end

    @testset "sampling-scheme-simulation-invalid-num-simulated-series" begin
        d = deepcopy(SAMPLING_SIMULATION_DICT)
        d["num_simulated_series"] = 0
        @test_throws r"simulation - num_simulated_series \(0\) must be positive" Engines.SDDPSimulationTaskDefinition(
            d
        )
    end

    @testset "sampling-scheme-simulation-missing-parallel-scheme" begin
        d = deepcopy(SAMPLING_SIMULATION_DICT)
        delete!(d, "parallel_scheme")
        @test_throws r"simulation - key 'parallel_scheme' not found" Engines.SDDPSimulationTaskDefinition(
            d
        )
    end
end
