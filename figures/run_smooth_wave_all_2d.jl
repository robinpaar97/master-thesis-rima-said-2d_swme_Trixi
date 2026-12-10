using Trixi

###############################################################################
# Runs the smooth-wave-with-friction test at all 4 polynomial degrees (matching the original
# Figure 1), each into its own output directory, so a single command produces everything
# plot_figure1_from_restart_2d.jl needs.  
#
# replace_assignments_recursive=true is needed because both `basis` and `output_directory`
# actually live inside the nested setup_smooth_wave_2d.jl / elixir's own callback section 

elixir_path = joinpath(@__DIR__, "..", "examples",
                       "elixir_shallowwater_moments_smooth_wave_2d.jl")

polydegs = [1, 2, 3, 4]

for polydeg in polydegs
    println("=== Running polydeg=$polydeg -> out_p$polydeg/ ===")
    trixi_include(elixir_path,
                 output_directory = "out_p$polydeg",
                 replace_assignments_recursive = true,
                 basis = LobattoLegendreBasis(polydeg))
end

println("=== All 4 runs finished: out_p1/, out_p2/, out_p3/, out_p4/ ===")
println("Run plot_figure1_from_restart_2d.jl next to produce the comparison figure.")