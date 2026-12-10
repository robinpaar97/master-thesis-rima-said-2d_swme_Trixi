using Trixi

###############################################################################
# Runs both the WB (entropy-stable) and NWB (plain dissipation) configurations of the
# genuinely-2D radial lake-at-rest test back to back, into their own output directories,
# distinct from the x-only test's out_wb/out_nwb.  

elixir_path = joinpath(@__DIR__, "..", "examples",
                       "elixir_shallowwater_moments_stone_throw_radial_2d.jl")

println("=== Running WB (radial, entropy-stable dissipation) -> out_wb_radial/ ===")
trixi_include(elixir_path,
             output_directory = "out_wb_radial")


println("=== WB finished. Running NWB (radial, plain dissipation) -> out_nwb_radial/ ===")
trixi_include(elixir_path,
             output_directory = "out_nwb_radial",
             replace_assignments_recursive = true,
             surface_flux = (FluxPlusDissipation(flux_ec,
                                                 DissipationLocalLaxFriedrichs(Trixi.max_abs_speed)),
                             flux_nonconservative_ec))

println("=== Both runs finished. out_wb_radial/ has WB, out_nwb_radial/ has NWB. ===")
println("Run plot_figure4_radial_from_restart_2d.jl next to produce the comparison figures.")