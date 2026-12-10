using Trixi
using DelimitedFiles

###############################################################################
# Runs the same per-iteration loop Trixi's own `convergence_test` does internally (verified
# directly against its source: `l2_error, linf_error = analysis_callback(sol)` right after each
# run), but saves each iteration's results to disk immediately instead of only at the very end.
# If a run gets killed partway, everything up to the last completed iteration is safely on disk,
# and re-running this script picks up exactly where it left off instead of starting over.
 

const RESULTS_FILE = joinpath(@__DIR__, "convergence_results_nonlinear.csv")
const ITERATIONS = 7  # 7 levels: matches the thesis' Table 1, K=2^4 through 2^10
const BASE_LEVEL = 4  # matches initial_refinement_level in the elixir itself, must match!
                      # if you change one, change the other, or the run and the recorded
                      # results/plot will silently disagree about which K each row is

# Set to the nonlinear elixir instead if you want the nonlinear convergence test:
#   "elixir_shallowwater_moments_convergence_2d.jl"
const ELIXIR_NAME = "elixir_shallowwater_moments_convergence_2d.jl"

elixir_path = joinpath(@__DIR__, "..", "examples", ELIXIR_NAME)

# How many iterations are already done? (1 header row + 1 row per completed iteration)
completed = isfile(RESULTS_FILE) ? countlines(RESULTS_FILE) - 1 : 0
completed = max(completed, 0)

if completed >= ITERATIONS
    println("All $ITERATIONS iterations already completed in $RESULTS_FILE, nothing to do.")
else
    if completed == 0
        # Write header: iter, then l2_<var> for each variable, then linf_<var> for each
        # variable. Variable names aren't known until after the first run, so defer the
        # header to right after iteration 1 completes instead of guessing them here.
        println("Starting fresh, no previous results found.")
    else
        println("Resuming from iteration $(completed + 1)/$ITERATIONS ",
               "($completed already completed and saved).")
    end

    for iter in (completed + 1):ITERATIONS
        println("="^80)
        println("Running convergence iteration $iter/$ITERATIONS ",
               "(initial_refinement_level = $(BASE_LEVEL + iter - 1))")
        println("="^80)

        trixi_include(elixir_path, initial_refinement_level = BASE_LEVEL + iter - 1)

        # Read directly from analysis.dat (written because save_analysis=true is now set in
        # the elixir) instead of calling the dynamically-created analysis_callback object,
        # this sidesteps Julia's world-age restrictions entirely. 
        # Same header format Trixi always writes: "l2_<var>", "linf_<var>", space-separated 
        # values. last row = final timestep's values.
        mat, head = readdlm(joinpath("out_convergence_nonlinear", "analysis.dat"), header = true)
        head = vec(head)
        last_row = mat[end, :]

        l2_cols = findall(startswith("l2_"), head)
        linf_cols = findall(startswith("linf_"), head)
        l2_error = last_row[l2_cols]
        linf_error = last_row[linf_cols]

        # Write the header now, on the very first iteration, once we actually know the
        # variable names, taken straight from analysis.dat's own header (stripping "l2_"),
        # NOT from referencing `equations` directly (also dynamically defined by trixi_include,
        # so also subject to the exact same world-age problem this rewrite avoids).
        if iter == 1
            variablenames = [replace(head[c], "l2_" => "") for c in l2_cols]
            header = vcat(["iter"], ["l2_$v" for v in variablenames],
                         ["linf_$v" for v in variablenames])
            open(RESULTS_FILE, "w") do io
                writedlm(io, [header], ',')
            end
        end

        row = vcat([iter], l2_error, linf_error)
        open(RESULTS_FILE, "a") do io
            writedlm(io, [row], ',')
        end

        println("Saved iteration $iter results to $RESULTS_FILE")
    end

    println("All $ITERATIONS iterations complete.")
end

println("Run plot_convergence_nonlinear_2d.jl next to see the EOC table and plot, works with ",
       "however many iterations are saved so far, doesn't require all of them to be done.")