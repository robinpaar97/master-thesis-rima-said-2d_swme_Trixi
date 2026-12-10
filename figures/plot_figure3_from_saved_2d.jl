using CairoMakie
using DelimitedFiles
using DataFrames
using LaTeXStrings

###############################################################################
# Direct 2D extension of plot_figure_3.jl from the 1D reproducibility repository, loaded
# directly from each run's saved analysis.dat instead of running inline. Run
# run_smooth_wave_figure3_all_2d.jl first to produce the 8 out_fig3_* folders.
#
# Pure time-series figure, no restart files, no Trixi/semi rebuilding needed at all, just
# plain file reads (same readdlm pattern already used successfully for stone_throw's WB/NWB
# analysis.dat comparisons).

nu_vals = [0.1, 0.2, 0.5, 1.0]

df_ns = []
df_mm = []

for nu_val in nu_vals
    mat, head = readdlm(joinpath("out_fig3_ns_$nu_val", "analysis.dat"), header = true)
    push!(df_ns, DataFrame(mat, vec(head)))
end

for nu_val in nu_vals
    mat, head = readdlm(joinpath("out_fig3_mm_$nu_val", "analysis.dat"), header = true)
    push!(df_mm, DataFrame(mat, vec(head)))
end

###############################################################################
# Create plot, same 2-panel (Ns, Manning) layout as the original plot_figure_3.jl

colors = Makie.wong_colors()
sizelblx = 20
sizelbly = 20

with_theme(theme_latexfonts(),fontsize = 20) do
    f = Figure(size = (800, 400))

    g_ns = f[1, 1] = GridLayout()
    g_mm = f[1, 2] = GridLayout()

    ax_ns = Axis(g_ns[1, 1], xlabel = L"t", ylabel = L"\mathcal{D}_{\textrm{Ns}}",
                xlabelsize = sizelblx, ylabelsize = sizelbly)
    ax_mm = Axis(g_mm[1, 1], xlabel = L"t", ylabel = L"\mathcal{D}_{\textrm{NM}}",
                xlabelsize = sizelblx, ylabelsize = sizelbly)

    for (i, nu_val) in enumerate(nu_vals)
        lines!(ax_ns, df_ns[i].time, df_ns[i].var"dwdP_Ns", color = colors[i],
              linewidth = 2)
        lines!(ax_mm, df_mm[i].time, df_mm[i].var"dwdP_MM", color = colors[i],
              linewidth = 2)
    end

    # Reference line at zero, friction should be entropy-dissipative, so these curves should
    # stay at or below this line
    lines!(ax_ns, df_ns[1].time, 0.0 * df_ns[1].var"dwdP_Ns", color = :black,
          linestyle = :dash, linewidth = 1)
    lines!(ax_mm, df_mm[1].time, 0.0 * df_mm[1].var"dwdP_MM", color = :black,
          linestyle = :dash, linewidth = 1)

    for ax in (ax_ns, ax_mm)
        Makie.xlims!(ax, (-0.01, 1.0))
        ax.xticklabelsize = 15
        ax.yticklabelsize = 15
    end

    legend = Legend(f[2, 1:2],
                    [[LineElement(linestyle = :solid, color = colors[i], linewidth = 2)
                      for i in 1:length(nu_vals)]...],
                    [[L"\nu=%$(nu_val)" for nu_val in nu_vals]...],
                    labelsize = 20)

    legend.orientation = :horizontal

    save("Figure3_2D.pdf", f)
end

println("Saved Figure3_2D.pdf")