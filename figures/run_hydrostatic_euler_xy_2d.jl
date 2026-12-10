using Trixi

###############################################################################
# Runs the (x,y)-varying hydrostatic Euler comparison test. Single run, same cost profile as
# run_hydrostatic_euler_2d.jl (K=16, N=4, no shock-capturing, tspan=5.0)  

elixir_path = joinpath(@__DIR__, "..", "examples",
                       "elixir_shallowwater_moments_hydrostatic_euler_xy_2d.jl")

println("=== Running (x,y)-varying hydrostatic Euler comparison -> out_hydrostatic_euler_xy/ ===")
trixi_include(elixir_path)

println("=== Finished. out_hydrostatic_euler_xy/ has the results. ===")
println("Run plot_hydrostatic_euler_xy_comparison_2d.jl next.")