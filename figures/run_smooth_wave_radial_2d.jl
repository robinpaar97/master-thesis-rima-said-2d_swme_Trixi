using Trixi

###############################################################################
# Runs the genuinely 2D radial smooth wave test. Single run.

elixir_path = joinpath(@__DIR__, "..", "examples",
                       "elixir_shallowwater_moments_smooth_wave_radial_2d.jl")

println("=== Running radial smooth wave -> out_smooth_wave_radial/ ===")
trixi_include(elixir_path)

println("=== Finished. out_smooth_wave_radial/ has the results. ===")
println("Run plot_smooth_wave_radial_from_restart_2d.jl next, or convert ",
       "out_smooth_wave_radial/solution_*.h5 with Trixi2Vtk for an animation in ParaView.")
