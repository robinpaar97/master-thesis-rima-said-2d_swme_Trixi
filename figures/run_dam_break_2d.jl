using Trixi

###############################################################################
# Runs the circular dam break test. 

elixir_path = joinpath(@__DIR__, "..", "examples", "elixir_shallowwater_moments_dam_break_2d.jl")

println("=== Running dam break -> out_dam_break/ ===")
trixi_include(elixir_path)

println("=== Finished. out_dam_break/ has the results. ===")
println("Run plot_dam_break_from_solution_2d.jl next, or convert out_dam_break/solution_*.h5 ",
       "with Trixi2Vtk for an animation in ParaView (see the README's visualization section).",
       " an animation is likely more informative than a single static plot for this test.")
