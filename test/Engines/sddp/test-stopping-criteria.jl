import SDDPlab: Engines, Utils

ITERATION_LIMIT_DICT = Dict{String,Any}("num_iterations" => 5)

TIME_LIMIT_DICT = Dict{String,Any}("time_seconds" => 5)

LOWER_BOUND_STABILITY_DICT = Dict{String,Any}("threshold" => 0.05, "num_iterations" => 5)

STATISTICAL_DICT = Dict{String,Any}(
    "num_replications" => 100, "iteration_period" => 10, "z_score" => 1.96
)

SIMULATION_STOPPING_DICT = Dict{String,Any}("replications" => 100, "period" => 5)

FIRST_STAGE_STOPPING_DICT = Dict{String,Any}("atol" => 1e-3, "iterations" => 5)

STOPPING_CHAIN_DICT = Dict{String,Any}(
    "rules" => Any[
        Dict{String,Any}(
            "kind" => "IterationLimit",
            "params" => Dict{String,Any}("num_iterations" => 100),
        ),
        Dict{String,Any}(
            "kind" => "LowerBoundStability",
            "params" => Dict{String,Any}("threshold" => 0.05, "num_iterations" => 10),
        ),
    ],
)

function __sc_build(kind::String, params::Dict{String,Any})
    return Utils.__single_object_factory(
        Engines,
        Dict{String,Any}("kind" => kind, "params" => params),
        Engines.StoppingCriteria;
        label = "stopping_criteria",
    )
end

@testset "engines-sddp-stopping-criteria" begin
    @testset "iteration-limit-valid" begin
        d = deepcopy(ITERATION_LIMIT_DICT)
        result = Engines.IterationLimit(d)
        @test result isa Engines.IterationLimit
        @test result.num_iterations == 5
    end

    @testset "iteration-limit-invalid-num_iterations" begin
        d = deepcopy(ITERATION_LIMIT_DICT)
        d["num_iterations"] = 0
        @test_throws r"IterationLimit - num_iterations \(0\) must be positive" Engines.IterationLimit(
            d
        )
    end

    @testset "iteration-limit-missing-num_iterations" begin
        d = deepcopy(ITERATION_LIMIT_DICT)
        delete!(d, "num_iterations")
        @test_throws r"IterationLimit - key 'num_iterations' not found" Engines.IterationLimit(
            d
        )
    end

    @testset "time-limit-valid" begin
        d = deepcopy(TIME_LIMIT_DICT)
        result = Engines.TimeLimit(d)
        @test result isa Engines.TimeLimit
        @test result.time_seconds == 5
    end

    @testset "time-limit-invalid-time_seconds" begin
        d = deepcopy(TIME_LIMIT_DICT)
        d["time_seconds"] = 0
        @test_throws r"TimeLimit - time_seconds \(0\) must be positive" Engines.TimeLimit(d)
    end

    @testset "time-limit-missing-time_seconds" begin
        d = deepcopy(TIME_LIMIT_DICT)
        delete!(d, "time_seconds")
        @test_throws r"TimeLimit - key 'time_seconds' not found" Engines.TimeLimit(d)
    end

    @testset "lower-bound-stability-valid" begin
        d = deepcopy(LOWER_BOUND_STABILITY_DICT)
        result = Engines.LowerBoundStability(d)
        @test result isa Engines.LowerBoundStability
        @test result.threshold == 0.05
        @test result.num_iterations == 5
    end

    @testset "lower-bound-stability-invalid-threshold" begin
        d = deepcopy(LOWER_BOUND_STABILITY_DICT)
        d["threshold"] = 1.5
        @test_throws r"LowerBoundStability - threshold \(1\.5\) must be in \(0\.0, 1\.0\)" Engines.LowerBoundStability(
            d
        )
    end

    @testset "lower-bound-stability-negative-threshold" begin
        d = deepcopy(LOWER_BOUND_STABILITY_DICT)
        d["threshold"] = -0.05
        @test_throws r"LowerBoundStability - threshold \(-0\.05\) must be in" Engines.LowerBoundStability(
            d
        )
    end

    @testset "lower-bound-stability-invalid-num_iterations" begin
        d = deepcopy(LOWER_BOUND_STABILITY_DICT)
        d["num_iterations"] = 0
        @test_throws r"LowerBoundStability - num_iterations \(0\) must be positive" Engines.LowerBoundStability(
            d
        )
    end

    @testset "lower-bound-stability-missing-threshold" begin
        d = deepcopy(LOWER_BOUND_STABILITY_DICT)
        delete!(d, "threshold")
        @test_throws r"LowerBoundStability - key 'threshold' not found" Engines.LowerBoundStability(
            d
        )
    end

    @testset "statistical-valid" begin
        d = deepcopy(STATISTICAL_DICT)
        result = Engines.Statistical(d)
        @test result isa Engines.Statistical
        @test result.num_replications == 100
        @test result.iteration_period == 10
        @test result.z_score == 1.96
    end

    @testset "statistical-invalid-replications" begin
        d = deepcopy(STATISTICAL_DICT)
        d["num_replications"] = 0
        @test_throws r"Statistical - num_replications \(0\) must be positive" Engines.Statistical(
            d
        )
    end

    @testset "statistical-invalid-iteration_period" begin
        d = deepcopy(STATISTICAL_DICT)
        d["iteration_period"] = 0
        @test_throws r"Statistical - iteration_period \(0\) must be positive" Engines.Statistical(
            d
        )
    end

    @testset "statistical-invalid-z_score" begin
        d = deepcopy(STATISTICAL_DICT)
        d["z_score"] = -1.0
        @test_throws r"Statistical - z_score \(-1\.0\) must be positive" Engines.Statistical(
            d
        )
    end

    @testset "statistical-missing-z_score" begin
        d = deepcopy(STATISTICAL_DICT)
        delete!(d, "z_score")
        @test_throws r"Statistical - key 'z_score' not found" Engines.Statistical(d)
    end

    @testset "simulation-stopping-valid" begin
        d = deepcopy(SIMULATION_STOPPING_DICT)
        result = Engines.SimulationStopping(d)
        @test result isa Engines.SimulationStopping
        @test result.replications == 100
        @test result.period == 5
    end

    @testset "simulation-stopping-invalid-replications" begin
        d = deepcopy(SIMULATION_STOPPING_DICT)
        d["replications"] = 0
        @test_throws r"SimulationStopping - replications \(0\) must be positive" Engines.SimulationStopping(
            d
        )
    end

    @testset "simulation-stopping-invalid-period" begin
        d = deepcopy(SIMULATION_STOPPING_DICT)
        d["period"] = -1
        @test_throws r"SimulationStopping - period \(-1\) must be positive" Engines.SimulationStopping(
            d
        )
    end

    @testset "simulation-stopping-missing-period" begin
        d = deepcopy(SIMULATION_STOPPING_DICT)
        delete!(d, "period")
        @test_throws r"SimulationStopping - key 'period' not found" Engines.SimulationStopping(
            d
        )
    end

    @testset "first-stage-stopping-valid" begin
        d = deepcopy(FIRST_STAGE_STOPPING_DICT)
        result = Engines.FirstStageStopping(d)
        @test result isa Engines.FirstStageStopping
        @test result.atol == 1e-3
        @test result.iterations == 5
    end

    @testset "first-stage-stopping-invalid-atol" begin
        d = deepcopy(FIRST_STAGE_STOPPING_DICT)
        d["atol"] = -0.01
        @test_throws r"FirstStageStopping - atol \(-0\.01\) must be positive" Engines.FirstStageStopping(
            d
        )
    end

    @testset "first-stage-stopping-invalid-iterations" begin
        d = deepcopy(FIRST_STAGE_STOPPING_DICT)
        d["iterations"] = 0
        @test_throws r"FirstStageStopping - iterations \(0\) must be positive" Engines.FirstStageStopping(
            d
        )
    end

    @testset "first-stage-stopping-missing-atol" begin
        d = deepcopy(FIRST_STAGE_STOPPING_DICT)
        delete!(d, "atol")
        @test_throws r"FirstStageStopping - key 'atol' not found" Engines.FirstStageStopping(
            d
        )
    end

    @testset "stopping-chain-valid" begin
        result = __sc_build("StoppingChain", deepcopy(STOPPING_CHAIN_DICT))
        @test result isa Engines.StoppingChain
        @test length(result.rules) == 2
        @test result.rules[1] isa Engines.IterationLimit
        @test result.rules[2] isa Engines.LowerBoundStability
    end

    @testset "stopping-chain-empty-rules" begin
        @test_throws r"StoppingChain - rules .* must be non-empty" __sc_build(
            "StoppingChain", Dict{String,Any}("rules" => Any[])
        )
    end

    @testset "stopping-chain-missing-rules" begin
        @test_throws r"StoppingChain - key 'rules' not found" __sc_build(
            "StoppingChain", Dict{String,Any}()
        )
    end

    @testset "stopping-chain-rules-not-a-vector" begin
        @test_throws r"StoppingChain - Key 'rules' .* can't be converted" __sc_build(
            "StoppingChain", Dict{String,Any}("rules" => 1)
        )
    end

    @testset "stopping-chain-rule-not-a-dict" begin
        @test_throws r"StoppingChain - Key 'rules' .* can't be converted" __sc_build(
            "StoppingChain", Dict{String,Any}("rules" => Any[1])
        )
    end

    @testset "stopping-chain-invalid-inner-rule" begin
        d = Dict{String,Any}(
            "rules" => Any[Dict{String,Any}(
                "kind" => "IterationLimit",
                "params" => Dict{String,Any}("num_iterations" => 0),
            ),],
        )
        @test_throws r"IterationLimit - num_iterations \(0\) must be positive" __sc_build(
            "StoppingChain", d
        )
    end

    @testset "stopping-chain-unknown-kind" begin
        d = Dict{String,Any}(
            "rules" =>
                Any[Dict{String,Any}("kind" => "Bogus", "params" => Dict{String,Any}()),],
        )
        @test_throws r"StoppingChain rules\[1\] - Kind \(Bogus\) not recognized" __sc_build(
            "StoppingChain", d
        )
    end

    @testset "stopping-chain-wrong-slot" begin
        d = Dict{String,Any}(
            "rules" => Any[Dict{String,Any}(
                "kind" => "Expectation", "params" => Dict{String,Any}()
            ),],
        )
        @test_throws r"StoppingChain rules\[1\] - Kind \(Expectation\) is not a" __sc_build(
            "StoppingChain", d
        )
    end

    @testset "stopping-chain-failing-rule-index" begin
        d = Dict{String,Any}(
            "rules" => Any[
                Dict{String,Any}(
                    "kind" => "IterationLimit",
                    "params" => Dict{String,Any}("num_iterations" => 10),
                ),
                Dict{String,Any}("kind" => "Bogus", "params" => Dict{String,Any}()),
            ],
        )
        @test_throws r"StoppingChain rules\[2\] - Kind \(Bogus\) not recognized" __sc_build(
            "StoppingChain", d
        )
    end

    @testset "stopping-chain-slot-guard-rejects-non-criteria" begin
        @test_throws r"stopping_criteria - Kind \(Expectation\) is not a" __sc_build(
            "Expectation", Dict{String,Any}()
        )
    end
end
