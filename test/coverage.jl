# Runs the test suite with coverage and reports line coverage of `src/`.
#
# Usage (from the repository root):
#     julia --project test/coverage.jl              # run tests, report, enforce 90%
#     julia --project test/coverage.jl 85           # custom minimum percentage
#     julia --project test/coverage.jl --report-only  # reuse existing .cov files
#
# Exits with status 1 when total coverage is below the minimum.

using Pkg

const ROOT = dirname(@__DIR__)
const SRC = joinpath(ROOT, "src")
const REPORT_ONLY = "--report-only" in ARGS
const NUMERIC_ARGS = filter(a -> !startswith(a, "--"), ARGS)
const MIN_COVERAGE = isempty(NUMERIC_ARGS) ? 90.0 : parse(Float64, NUMERIC_ARGS[1])

# Coverage is reported even when some test fails, so the failure does not hide it.
tests_passed = REPORT_ONLY || try
    Pkg.test("SDDPlab"; coverage = true)
    true
catch err
    @error "Test suite failed" exception = err
    false
end

# Coverage.jl is only needed here, so keep it out of the package environment
Pkg.activate(; temp = true)
Pkg.add("Coverage"; io = devnull)
using Coverage
using Logging

coverage = with_logger(() -> process_folder(SRC), ConsoleLogger(stderr, Logging.Warn))
covered, total = get_summary(coverage)
percent = 100 * covered / total

println("\nLine coverage per file (src/):")
for fc in sort(coverage; by = fc -> fc.filename)
    c, t = get_summary(fc)
    t == 0 && continue
    pct = round(100 * c / t; digits = 1)
    println(rpad(relpath(fc.filename, ROOT), 52), lpad("$c/$t", 9), lpad("$pct%", 8))
end
println("\nTOTAL: $covered/$total lines = $(round(percent; digits = 2))%")

if !REPORT_ONLY
    with_logger(ConsoleLogger(stderr, Logging.Warn)) do
        clean_folder(SRC)
        clean_folder(joinpath(ROOT, "test"))
    end
end

tests_passed || exit(1)
if percent < MIN_COVERAGE
    println("Coverage below the $(MIN_COVERAGE)% minimum")
    exit(1)
end
