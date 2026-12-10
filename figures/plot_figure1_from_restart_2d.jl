using Trixi
using CairoMakie
using DelimitedFiles
using LaTeXStrings
using Glob

include("../src/main.jl")   

###############################################################################
# Direct 2D extension of plot_figure_1.jl from the 1D reproducibility repository, loaded
# from saved restart files instead of running all 4 polynomial degrees inline. Run
# run_smooth_wave_all_2d.jl first to produce out_p1/ through out_p4/.

setup_path = joinpath(@__DIR__, "..", "examples", "setup_smooth_wave_2d.jl")

pd_list = []
polydegs = [1, 2, 3, 4]

for polydeg in polydegs
    output_dir = "out_p$polydeg"

    trixi_include(setup_path,
                 basis = LobattoLegendreBasis(polydeg))

    restart_files = sort(glob("restart_*.h5", output_dir))
    @assert !isempty(restart_files) "No restart_*.h5 found in $output_dir, did that run finish with SaveRestartCallback active?"
    restart_file = restart_files[end]
    println("Loading (polydeg=$polydeg): ", restart_file)

    u_ode = Trixi.load_restart_file(semi, restart_file)
    push!(pd_list, PlotData2D(u_ode, semi))
end

# `pd["varname"]` returns a Trixi.PlotDataSeries wrapper (built for Plots.jl recipes, not
# direct array access)  unwrap to the raw matrix, same as the lake-at-rest scripts.
getdata(pd, varname) = (s = pd[varname]; s.plot_data.data[s.variable_id])
slice_at_y0(pd, varname) = (jy = argmin(abs.(pd.y)); getdata(pd, varname)[jy, :])   #data is [y_index, x_index]

# Read reference file (x, h, v, a1, a2, b: 6 columns, same as the 1D script reads it)
pd_ref = readdlm(joinpath(@__DIR__, "soln10_Euler_HLL2500.dat"), Float64, header = false)

###############################################################################
# Create plot, same 4-panel layout (h, u_m, alpha_1, alpha_2) and reference-overlay style
# as the original plot_figure_1.jl

colors = Makie.wong_colors()
sizelblx = 20
sizelbly = 20

with_theme(theme_latexfonts(),fontsize = 20) do
    f = Figure(size = (800, 650))

    g_h = f[1, 1] = GridLayout()
    g_v = f[1, 2] = GridLayout()
    g_a1 = f[2, 1] = GridLayout()
    g_a2 = f[2, 2] = GridLayout()

    ax_h = Axis(g_h[1, 1], xlabel = L"x", ylabel = L"h", xlabelsize = sizelblx,
               ylabelsize = sizelbly)
    ax_v = Axis(g_v[1, 1], xlabel = L"x", ylabel = L"u_m", xlabelsize = sizelblx,
               ylabelsize = sizelbly)
    ax_a1 = Axis(g_a1[1, 1], xlabel = L"x", ylabel = L"\alpha_1", xlabelsize = sizelblx,
                ylabelsize = sizelbly)
    ax_a2 = Axis(g_a2[1, 1], xlabel = L"x", ylabel = L"\alpha_2", xlabelsize = sizelblx,
                ylabelsize = sizelbly)

    for (i, polydeg) in enumerate(polydegs)
        pd = pd_list[i]
        lines!(ax_h, pd.x, slice_at_y0(pd, "H"), color = colors[i],
              label = L"P=%$(polydeg)", linewidth = 2)
        lines!(ax_v, pd.x, slice_at_y0(pd, "v1"), color = colors[i],
              label = L"P=%$(polydeg)", linewidth = 2)
        lines!(ax_a1, pd.x, slice_at_y0(pd, "a1"), color = colors[i],
              label = L"P=%$(polydeg)", linewidth = 2)
        lines!(ax_a2, pd.x, slice_at_y0(pd, "a2"), color = colors[i],
              label = L"P=%$(polydeg)", linewidth = 2)
    end

    lines!(ax_h, pd_ref[:, 1], pd_ref[:, 2], label = "Ref", color = :black,
          linestyle = :dash, linewidth = 3)
    lines!(ax_v, pd_ref[:, 1], pd_ref[:, 3], label = "Ref", color = :black,
          linestyle = :dash, linewidth = 3)
    lines!(ax_a1, pd_ref[:, 1], pd_ref[:, 4], label = "Ref", color = :black,
          linestyle = :dash, linewidth = 3)
    lines!(ax_a2, pd_ref[:, 1], pd_ref[:, 5], label = "Ref", color = :black,
          linestyle = :dash, linewidth = 3)

    for ax in (ax_h, ax_v, ax_a1, ax_a2)
        Makie.xlims!(ax, (-1.0, 1.0))
        ax.xticklabelsize = 15
        ax.yticklabelsize = 15
    end

    legend = Legend(f[3, 1:2],
                    [
                        [LineElement(linestyle = :solid, color = colors[i], linewidth = 2)
                         for i in 1:length(polydegs)]...,
                        LineElement(linestyle = :dash, color = :black, linewidth = 3)],
                    [[L"P=%$(polydeg)" for polydeg in polydegs]..., "Ref"],
                    labelsize = 20)

    legend.orientation = :horizontal

    save("Figure1_2D.pdf", f)
end

println("Saved Figure1_2D.pdf")