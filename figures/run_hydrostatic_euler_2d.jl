using Trixi

###############################################################################
# Runs the hydrostatic Euler comparison test. Single run, modest resolution/cost (level=4,
# tspan=5.0, smooth solution, no shock-capturing)  

elixir_path = joinpath(@__DIR__, "..", "examples",
                       "elixir_shallowwater_moments_hydrostatic_euler_2d.jl")

println("=== Running hydrostatic Euler comparison -> out_hydrostatic_euler/ ===")
trixi_include(elixir_path)

println("=== Finished. out_hydrostatic_euler/ has the results. ===")
println("Run plot_hydrostatic_euler_comparison_2d.jl next.")
