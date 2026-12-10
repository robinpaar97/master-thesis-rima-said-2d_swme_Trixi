using Trixi

###############################################################################
# Runs the entropy-dissipation-of-friction test (matching the original Figure 3): sweeps the
# friction coefficient nu across [0.1, 0.2, 0.5, 1.0], for both the Newtonian-slip and Manning
# friction models, 8 runs total, each into its own output directory.
#
# Uses the LINEARIZED model (ShallowWaterLinearizedMomentEquations2D), matching the original
# script exactly.
#
# Pure time-series data (analysis.dat), no restart files or spatial slicing needed at all for
# this one, since dwdP_Ns/dwdP_MM are scalar diagnostics over time, not spatial fields.
 

elixir_path = joinpath(@__DIR__, "..", "examples",
                       "elixir_shallowwater_moments_smooth_wave_2d.jl")

nu_vals = [0.1, 0.2, 0.5, 1.0]

# Newtonian slip friction sweep
for nu_val in nu_vals
    println("=== Running Ns friction, nu=$nu_val -> out_fig3_ns_$nu_val/ ===")
    trixi_include(elixir_path,
                 output_directory = "out_fig3_ns_$nu_val",
                 replace_assignments_recursive = true,
                 equations = ShallowWaterLinearizedMomentEquations2D(gravity = 9.81,
                                                                     H0 = 0.0,
                                                                     n_moments = 2,
                                                                     nu = nu_val),
                 source_terms = TrixiShallowWater.source_term_bottom_friction,
                 extra_analysis_integrals = (dwdP_Ns,))
end

# Manning friction sweep
for nu_val in nu_vals
    println("=== Running Manning friction, nu=$nu_val -> out_fig3_mm_$nu_val/ ===")
    trixi_include(elixir_path,
                 output_directory = "out_fig3_mm_$nu_val",
                 replace_assignments_recursive = true,
                 equations = ShallowWaterLinearizedMomentEquations2D(gravity = 9.81,
                                                                     H0 = 0.0,
                                                                     n_moments = 2,
                                                                     nu = nu_val),
                 source_terms = source_term_manning_friction,
                 extra_analysis_integrals = (dwdP_MM,))
end

println("=== All 8 runs finished ===")
println("Run plot_figure3_from_saved_2d.jl next to produce the comparison figure.")