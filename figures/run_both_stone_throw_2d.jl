using Trixi

###############################################################################
# Runs both the WB (entropy-stable) and NWB (plain dissipation) configurations of the
# lake-at-rest test back to back, into separate output directories, so a single command
# produces everything plot_figure4_from_restart_2d.jl needs.
#
# Both runs use the NONLINEAR model (ShallowWaterMomentEquations2D), this is now
# setup_stone_throw_2d.jl's own default (fixed at the source, not overridden here), matching
# the 1D paper's stated description of Example 4.

elixir_path = joinpath(@__DIR__, "..", "examples",
                       "elixir_shallowwater_moments_stone_throw_2d.jl")

println("=== Running WB (nonlinear model, entropy-stable dissipation) -> out_wb/ ===")
trixi_include(elixir_path,
             output_directory = "out_wb")
             # no equations/surface_flux override, uses the elixir's own defaults
             # (nonlinear model, DissipationLaxFriedrichsEntropyVariables), i.e. the WB case

println("=== WB finished. Running NWB (nonlinear model, plain dissipation) -> out_nwb/ ===")
trixi_include(elixir_path,
             output_directory = "out_nwb",
             replace_assignments_recursive = true,
             surface_flux = (FluxPlusDissipation(flux_ec,
                                                 DissipationLocalLaxFriedrichs(Trixi.max_abs_speed)),
                             flux_nonconservative_ec))

println("=== Both runs finished. out_wb/ has WB, out_nwb/ has NWB (both nonlinear model). ===")
println("Run plot_figure4_from_restart_2d.jl next to produce the comparison figures.")