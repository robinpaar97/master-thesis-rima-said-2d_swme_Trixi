using Trixi

###############################################################################
# Runs the dam break test with nonzero initial moments. Single run, same cost profile as
# setup_dam_break_2d.jl (same domain, resolution, tspan).

elixir_path = joinpath(@__DIR__, "..", "examples",
                       "elixir_shallowwater_moments_dam_break_moments_2d.jl")

println("=== Running dam break (nonzero initial moments) -> out_dam_break_moments/ ===")
trixi_include(elixir_path)

println("=== Finished. out_dam_break_moments/ has the results. ===")
println("Run plot_dam_break_moments_from_solution_2d.jl next.")
