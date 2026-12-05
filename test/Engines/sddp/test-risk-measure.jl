import SDDPlab: Engines

EXPECTATION_DICT = Dict{String,Any}()
WORSTCASE_DICT = Dict{String,Any}()
AVAR_DICT = Dict{String,Any}("alpha" => 0.5)
CVAR_DICT = Dict{String,Any}("alpha" => 0.2, "lambda" => 0.5)
ENTROPIC_DICT = Dict{String,Any}("theta" => 0.1)
WASSERSTEIN_RM_DICT = Dict{String,Any}("alpha" => 0.5)
MODIFIED_CHI_SQUARED_DICT = Dict{String,Any}("radius" => 0.1, "minimum_std" => 0.25)

function __rm_measure(weight, kind::String, params::Dict{String,Any})
    return Dict{String,Any}(
        "weight" => weight,
        "risk_measure" => Dict{String,Any}("kind" => kind, "params" => params),
    )
end

CONVEX_COMBINATION_DICT = Dict{String,Any}(
    "measures" => Any[
        __rm_measure(0.5, "Expectation", Dict{String,Any}()),
        __rm_measure(0.5, "AVaR", Dict{String,Any}("alpha" => 0.1)),
    ],
)

@testset "engines-sddp-risk-measure" begin
    @testset "expectation-valid" begin
        @test Engines.Expectation(deepcopy(EXPECTATION_DICT)) isa Engines.Expectation
    end

    @testset "worstcase-valid" begin
        @test Engines.WorstCase(deepcopy(WORSTCASE_DICT)) isa Engines.WorstCase
    end

    @testset "avar-valid" begin
        result = Engines.AVaR(deepcopy(AVAR_DICT))
        @test result isa Engines.AVaR
        @test result.alpha == 0.5
    end

    @testset "avar-invalid-alpha" begin
        d = deepcopy(AVAR_DICT)
        d["alpha"] = -0.1
        @test_throws r"AVaR - alpha \(-0\.1\) must be in \[0\.0, 1\.0\]" Engines.AVaR(d)
    end

    @testset "avar-missing-alpha" begin
        d = deepcopy(AVAR_DICT)
        delete!(d, "alpha")
        @test_throws r"AVaR - key 'alpha' not found" Engines.AVaR(d)
    end

    @testset "avar-alpha-not-a-number" begin
        d = deepcopy(AVAR_DICT)
        d["alpha"] = "abc"
        @test_throws r"AVaR - Key 'alpha' \(abc\) can't be converted" Engines.AVaR(d)
    end

    @testset "cvar-valid" begin
        result = Engines.CVaR(deepcopy(CVAR_DICT))
        @test result isa Engines.CVaR
        @test result.alpha == 0.2
        @test result.lambda == 0.5
    end

    @testset "cvar-invalid-alpha" begin
        d = deepcopy(CVAR_DICT)
        d["alpha"] = 1.5
        @test_throws r"CVaR - alpha \(1\.5\) must be in \[0\.0, 1\.0\]" Engines.CVaR(d)
    end

    @testset "cvar-invalid-lambda" begin
        d = deepcopy(CVAR_DICT)
        d["lambda"] = 1.1
        @test_throws r"CVaR - lambda \(1\.1\) must be in \[0\.0, 1\.0\]" Engines.CVaR(d)
    end

    @testset "cvar-missing-lambda" begin
        d = deepcopy(CVAR_DICT)
        delete!(d, "lambda")
        @test_throws r"CVaR - key 'lambda' not found" Engines.CVaR(d)
    end

    @testset "entropic-valid" begin
        result = Engines.Entropic(deepcopy(ENTROPIC_DICT))
        @test result isa Engines.Entropic
        @test result.theta == 0.1
    end

    @testset "entropic-invalid-theta-negative" begin
        d = deepcopy(ENTROPIC_DICT)
        d["theta"] = -1.0
        @test_throws r"Entropic - theta \(-1\.0\) must be positive" Engines.Entropic(d)
    end

    @testset "entropic-invalid-theta-zero" begin
        d = deepcopy(ENTROPIC_DICT)
        d["theta"] = 0.0
        @test_throws r"Entropic - theta \(0\.0\) must be positive" Engines.Entropic(d)
    end

    @testset "entropic-missing-theta" begin
        @test_throws r"Entropic - key 'theta' not found" Engines.Entropic(
            Dict{String,Any}()
        )
    end

    @testset "wasserstein-rm-valid" begin
        result = Engines.WassersteinRM(deepcopy(WASSERSTEIN_RM_DICT))
        @test result isa Engines.WassersteinRM
        @test result.alpha == 0.5
    end

    @testset "wasserstein-rm-invalid-alpha-zero" begin
        d = deepcopy(WASSERSTEIN_RM_DICT)
        d["alpha"] = 0.0
        @test_throws r"WassersteinRM - alpha \(0\.0\) must be in \(0\.0, 1\.0\)" Engines.WassersteinRM(
            d
        )
    end

    @testset "wasserstein-rm-invalid-alpha-one" begin
        d = deepcopy(WASSERSTEIN_RM_DICT)
        d["alpha"] = 1.0
        @test_throws r"WassersteinRM - alpha \(1\.0\) must be in \(0\.0, 1\.0\)" Engines.WassersteinRM(
            d
        )
    end

    @testset "wasserstein-rm-invalid-alpha-above" begin
        d = deepcopy(WASSERSTEIN_RM_DICT)
        d["alpha"] = 1.5
        @test_throws r"WassersteinRM - alpha \(1\.5\) must be in \(0\.0, 1\.0\)" Engines.WassersteinRM(
            d
        )
    end

    @testset "wasserstein-rm-invalid-alpha-negative" begin
        d = deepcopy(WASSERSTEIN_RM_DICT)
        d["alpha"] = -0.1
        @test_throws r"WassersteinRM - alpha \(-0\.1\) must be in \(0\.0, 1\.0\)" Engines.WassersteinRM(
            d
        )
    end

    @testset "wasserstein-rm-missing-alpha" begin
        @test_throws r"WassersteinRM - key 'alpha' not found" Engines.WassersteinRM(
            Dict{String,Any}()
        )
    end

    @testset "modified-chi-squared-valid" begin
        result = Engines.ModifiedChiSquared(deepcopy(MODIFIED_CHI_SQUARED_DICT))
        @test result isa Engines.ModifiedChiSquared
        @test result.radius == 0.1
        @test result.minimum_std == 0.25
    end

    @testset "modified-chi-squared-invalid-radius-negative" begin
        d = deepcopy(MODIFIED_CHI_SQUARED_DICT)
        d["radius"] = -0.1
        @test_throws r"ModifiedChiSquared - radius \(-0\.1\) must be positive" Engines.ModifiedChiSquared(
            d
        )
    end

    @testset "modified-chi-squared-invalid-radius-zero" begin
        d = deepcopy(MODIFIED_CHI_SQUARED_DICT)
        d["radius"] = 0.0
        @test_throws r"ModifiedChiSquared - radius \(0\.0\) must be positive" Engines.ModifiedChiSquared(
            d
        )
    end

    @testset "modified-chi-squared-invalid-minimum-std-zero" begin
        d = deepcopy(MODIFIED_CHI_SQUARED_DICT)
        d["minimum_std"] = 0.0
        @test_throws r"ModifiedChiSquared - minimum_std \(0\.0\) must be in \(0\.0, 1\.0\)" Engines.ModifiedChiSquared(
            d
        )
    end

    @testset "modified-chi-squared-invalid-minimum-std-one" begin
        d = deepcopy(MODIFIED_CHI_SQUARED_DICT)
        d["minimum_std"] = 1.0
        @test_throws r"ModifiedChiSquared - minimum_std \(1\.0\) must be in \(0\.0, 1\.0\)" Engines.ModifiedChiSquared(
            d
        )
    end

    @testset "modified-chi-squared-missing-radius" begin
        d = deepcopy(MODIFIED_CHI_SQUARED_DICT)
        delete!(d, "radius")
        @test_throws r"ModifiedChiSquared - key 'radius' not found" Engines.ModifiedChiSquared(
            d
        )
    end

    @testset "modified-chi-squared-missing-minimum-std" begin
        d = deepcopy(MODIFIED_CHI_SQUARED_DICT)
        delete!(d, "minimum_std")
        @test_throws r"ModifiedChiSquared - key 'minimum_std' not found" Engines.ModifiedChiSquared(
            d
        )
    end

    @testset "convex-combination-valid" begin
        result = Engines.ConvexCombination(deepcopy(CONVEX_COMBINATION_DICT))
        @test result isa Engines.ConvexCombination
        @test length(result.measures) == 2
        @test result.measures[1][1] == 0.5
        @test result.measures[1][2] isa Engines.Expectation
        @test result.measures[2][1] == 0.5
        @test result.measures[2][2] isa Engines.AVaR
    end

    @testset "convex-combination-integer-weight" begin
        d = Dict{String,Any}(
            "measures" => Any[__rm_measure(1, "Expectation", Dict{String,Any}())]
        )
        result = Engines.ConvexCombination(d)
        @test result.measures[1][1] === 1.0
    end

    @testset "convex-combination-with-nested-entropic" begin
        d = Dict{String,Any}(
            "measures" => Any[
                __rm_measure(0.7, "Expectation", Dict{String,Any}()),
                __rm_measure(0.3, "Entropic", Dict{String,Any}("theta" => 0.5)),
            ],
        )
        result = Engines.ConvexCombination(d)
        @test result isa Engines.ConvexCombination
        @test length(result.measures) == 2
        @test result.measures[2][2] isa Engines.Entropic
        @test result.measures[2][2].theta == 0.5
    end

    @testset "convex-combination-with-nested-convex-combination" begin
        d = Dict{String,Any}(
            "measures" => Any[__rm_measure(
                1.0, "ConvexCombination", deepcopy(CONVEX_COMBINATION_DICT)
            ),],
        )
        result = Engines.ConvexCombination(d)
        @test result.measures[1][2] isa Engines.ConvexCombination
        @test length(result.measures[1][2].measures) == 2
    end

    @testset "convex-combination-missing-measures" begin
        @test_throws r"ConvexCombination - key 'measures' not found" Engines.ConvexCombination(
            Dict{String,Any}()
        )
    end

    @testset "convex-combination-measures-not-a-vector" begin
        @test_throws r"ConvexCombination - Key 'measures' .* can't be converted" Engines.ConvexCombination(
            Dict{String,Any}("measures" => 1)
        )
    end

    @testset "convex-combination-measure-not-a-dict" begin
        @test_throws r"ConvexCombination - Key 'measures' .* can't be converted" Engines.ConvexCombination(
            Dict{String,Any}("measures" => Any[1])
        )
    end

    @testset "convex-combination-empty-measures" begin
        @test_throws r"ConvexCombination - measures .* must be non-empty" Engines.ConvexCombination(
            Dict{String,Any}("measures" => Any[])
        )
    end

    @testset "convex-combination-missing-weight" begin
        m = __rm_measure(1.0, "Expectation", Dict{String,Any}())
        delete!(m, "weight")
        d = Dict{String,Any}("measures" => Any[m])
        @test_throws r"ConvexCombination measures\[1\] - key 'weight' not found" Engines.ConvexCombination(
            d
        )
    end

    @testset "convex-combination-weight-not-a-number" begin
        d = Dict{String,Any}(
            "measures" => Any[__rm_measure("abc", "Expectation", Dict{String,Any}())]
        )
        @test_throws r"ConvexCombination measures\[1\] - Key 'weight' \(abc\) can't be converted" Engines.ConvexCombination(
            d
        )
    end

    @testset "convex-combination-invalid-weight-zero" begin
        d = Dict{String,Any}(
            "measures" => Any[
                __rm_measure(0.0, "Expectation", Dict{String,Any}()),
                __rm_measure(1.0, "AVaR", Dict{String,Any}("alpha" => 0.1)),
            ],
        )
        @test_throws r"ConvexCombination measures\[1\] - weight \(0\.0\) must be in \(0, 1\]" Engines.ConvexCombination(
            d
        )
    end

    @testset "convex-combination-invalid-weight-above-one" begin
        d = Dict{String,Any}(
            "measures" => Any[__rm_measure(1.5, "Expectation", Dict{String,Any}())]
        )
        @test_throws r"ConvexCombination measures\[1\] - weight \(1\.5\) must be in \(0, 1\]" Engines.ConvexCombination(
            d
        )
    end

    @testset "convex-combination-invalid-weights-sum" begin
        d = Dict{String,Any}(
            "measures" => Any[
                __rm_measure(0.5, "Expectation", Dict{String,Any}()),
                __rm_measure(0.4, "AVaR", Dict{String,Any}("alpha" => 0.1)),
            ],
        )
        @test_throws r"ConvexCombination - weights sum to 0\.9, expected 1\.0" Engines.ConvexCombination(
            d
        )
    end

    @testset "convex-combination-missing-risk-measure-key" begin
        m = __rm_measure(1.0, "Expectation", Dict{String,Any}())
        delete!(m, "risk_measure")
        d = Dict{String,Any}("measures" => Any[m])
        @test_throws r"ConvexCombination measures\[1\] - key 'risk_measure' not found" Engines.ConvexCombination(
            d
        )
    end

    @testset "convex-combination-unrecognized-inner-kind" begin
        d = Dict{String,Any}(
            "measures" => Any[__rm_measure(1.0, "Bogus", Dict{String,Any}())]
        )
        @test_throws r"ConvexCombination measures\[1\] risk_measure - Kind \(Bogus\) not recognized" Engines.ConvexCombination(
            d
        )
    end

    @testset "convex-combination-wrong-slot-inner-kind" begin
        d = Dict{String,Any}(
            "measures" => Any[
                __rm_measure(0.5, "Expectation", Dict{String,Any}()),
                __rm_measure(0.5, "Serial", Dict{String,Any}()),
            ],
        )
        @test_throws r"ConvexCombination measures\[2\] risk_measure - Kind \(Serial\) is not a" Engines.ConvexCombination(
            d
        )
    end

    @testset "convex-combination-invalid-inner-measure" begin
        d = Dict{String,Any}(
            "measures" => Any[
                __rm_measure(0.5, "Expectation", Dict{String,Any}()),
                __rm_measure(0.5, "AVaR", Dict{String,Any}("alpha" => -0.1)),
            ],
        )
        @test_throws r"AVaR - alpha \(-0\.1\) must be in \[0\.0, 1\.0\]" Engines.ConvexCombination(
            d
        )
    end

    @testset "convex-combination-first-failing-measure-throws" begin
        d = Dict{String,Any}(
            "measures" => Any[
                __rm_measure(0.0, "Expectation", Dict{String,Any}()),
                __rm_measure(0.5, "Bogus", Dict{String,Any}()),
            ],
        )
        @test_throws r"ConvexCombination measures\[1\] - weight \(0\.0\) must be in \(0, 1\]" Engines.ConvexCombination(
            d
        )
    end

    @testset "convex-combination-weights-sum-checked-after-build" begin
        d = Dict{String,Any}(
            "measures" => Any[
                __rm_measure(0.3, "Expectation", Dict{String,Any}()),
                __rm_measure(0.3, "AVaR", Dict{String,Any}("alpha" => -0.1)),
            ],
        )
        @test_throws r"AVaR - alpha \(-0\.1\) must be in \[0\.0, 1\.0\]" Engines.ConvexCombination(
            d
        )
    end
end
