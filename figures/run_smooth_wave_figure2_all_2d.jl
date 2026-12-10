using Trixi

###############################################################################
# Runs the smooth-wave-with-friction test at 3 different mesh resolutions (matching the
# original Figure 2's h-refinement comparison), at a fixed polynomial degree (the elixir's
# own default, polydeg=2), complementary to Figure 1, which instead fixes resolution and
# varies polynomial degree. Each level into its own output directory, so a single command
# produces everything plot_figure2_from_restart_2d.jl needs.
#
# NOTE on cost: the original 1D Figure 2 uses K=128,256,512 (initial_refinement_level=7,8,9).
# The 2D analog of K=512 is 512x512 ~ 262144 elements, which is a lot more expensive than the 1D case. 
#
# replace_assignments_recursive=true is needed because initial_refinement_level actually lives
# inside the nested setup_smooth_wave_2d.jl, not the elixir itself, same reasoning as
# run_smooth_wave_all_2d.jl's basis override.

elixir_path = joinpath(@__DIR__, "..", "examples",
                       "elixir_shallowwater_moments_smooth_wave_2d.jl")

ref_levels = [7, 8, 9]   # matches the 1D paper's literal K=128,256,512

for ref_level in ref_levels
    println("=== Running initial_refinement_level=$ref_level -> out_ref$ref_level/ ===")
    trixi_include(elixir_path,
                 output_directory = "out_ref$ref_level",
                 replace_assignments_recursive = true,
                 initial_refinement_level = ref_level)
                 # no basis override, uses the elixir's own default (P=2), matching the
                 # original Figure 2 exactly
end

println("=== All runs finished: ", join(["out_ref$l" for l in ref_levels], ", "), " ===")
println("Run plot_figure2_from_restart_2d.jl next to produce the comparison figure.")