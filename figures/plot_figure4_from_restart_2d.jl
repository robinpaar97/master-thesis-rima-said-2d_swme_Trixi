using Trixi
using CairoMakie
using DataFrames
using DelimitedFiles
using LaTeXStrings
using Glob

include("../src/main.jl")   

###############################################################################
# Full WB vs NWB comparison, loaded entirely from disk, no re-simulation of either case.
# Requires both runs to have already finished with SaveRestartCallback active, in separate
# output directories (out_wb/ for WB, out_nwb/ for NWB) 

function load_case(output_dir, surface_flux)
    mat, head = readdlm(joinpath(output_dir, "analysis.dat"), header = true)
    df = DataFrame(mat, vec(head))

    # Rebuild `semi` via setup_stone_throw_2d.jl: mesh/equations/solver/semi only, no tspan,
    # no callbacks, no solve(). Safe to call repeatedly: unlike reusing the full elixir (which
    # rebuilds AnalysisCallback too, silently truncating analysis.dat on every reload),
    # this never constructs any callback, so nothing on disk changes just from loading.
    setup_path = joinpath(@__DIR__, "..", "examples", "setup_stone_throw_2d.jl")
    trixi_include(setup_path,
                 surface_flux = surface_flux)

    restart_files = sort(glob("restart_*.h5", output_dir))
    @assert !isempty(restart_files) "No restart_*.h5 found in $output_dir, did that run finish with SaveRestartCallback active?"
    restart_file = restart_files[end]
    println("Loading: ", restart_file)

    u_ode = Trixi.load_restart_file(semi, restart_file)
    pd = PlotData2D(u_ode, semi)

    nvars = Trixi.nvariables(equations)
    wb_error = maximum(abs.(1.75 .- u_ode[1:nvars:end] .- u_ode[nvars:nvars:end]))

    return pd, df, wb_error
end

wb_flux = (FluxPlusDissipation(flux_ec,
                               DissipationLaxFriedrichsEntropyVariables(Trixi.max_abs_speed)),
          flux_nonconservative_ec)
nwb_flux = (FluxPlusDissipation(flux_ec,
                                DissipationLocalLaxFriedrichs(Trixi.max_abs_speed)),
           flux_nonconservative_ec)

pd_wb, df_wb, wb_error = load_case("out_wb", wb_flux)
pd_nwb, df_nwb, nwb_error = load_case("out_nwb", nwb_flux)

println("Maximum node-wise lake-at-rest error (WB): ", wb_error)
println("Maximum node-wise lake-at-rest error (NWB): ", nwb_error)

# `pd["varname"]` returns a Trixi.PlotDataSeries wrapper (built for Plots.jl recipes, not direct
# array access) unwrap to the raw matrix.
getdata(pd, varname) = (s = pd[varname]; s.plot_data.data[s.variable_id])

###############################################################################
## Figure: 2D heatmaps of H=h+b, v1, v2, alpha1 for WB vs NWB at final time

sizelblx = 20
sizelbly = 20

with_theme(theme_latexfonts(),fontsize = 25) do
    f = Figure(size = (1100, 900))
 
    labels = [("H", "H"), ("u_m", "v1"), ("v_m", "v2"), ("\\alpha_1", "a1")]

    axes_wb = Axis[]
    axes_nwb = Axis[]

    for (row, (label, varname)) in enumerate(labels)
        ax_wb = Axis(f[row, 1], xlabel = L"x", ylabel = L"y",
                    title = L"%$label \text{ (WB)}", xlabelsize = sizelblx, ylabelsize = sizelbly,
                    aspect = DataAspect())
        ax_nwb = Axis(f[row, 2], xlabel = L"x", ylabel = L"y",
                     title = L"%$label \text{ (NWB)}", xlabelsize = sizelblx, ylabelsize = sizelbly,
                     aspect = DataAspect())

        data_wb = getdata(pd_wb, varname)
        data_nwb = getdata(pd_nwb, varname)

        clims = (min(minimum(data_wb), minimum(data_nwb)),
                max(maximum(data_wb), maximum(data_nwb)))
        if clims[1] == clims[2]
            clims = (clims[1] - 1e-10, clims[2] + 1e-10)
        end

        # data is [y_index, x_index] but Makie's heatmap!(xs,ys,data) expects
        # [x_index, y_index] so transpose corrects it. rasterize=4: embeds each heatmap as a
        # bitmap instead of one vector shape per grid cell, same fix as the dam break figures
        hm_wb = heatmap!(ax_wb, pd_wb.x, pd_wb.y, data_wb', colorrange = clims, rasterize = 4)
        heatmap!(ax_nwb, pd_nwb.x, pd_nwb.y, data_nwb', colorrange = clims, rasterize = 4)
        Colorbar(f[row, 3], hm_wb)

        push!(axes_wb, ax_wb)
        push!(axes_nwb, ax_nwb)
    end

    for ax in vcat(axes_wb, axes_nwb)
        ax.xticklabelsize = 15
        ax.yticklabelsize = 15
    end

    save("Figure4_2D.pdf", f)
end

println("Saved Figure4_2D.pdf")

###############################################################################
## Figure: 1D-slice recreation of the original 1D paper's Figure 4 format (quantity vs x at
## t=8000, WB vs NWB overlaid), taken as a slice through y=0. This test's perturbation only
## varies in x by construction, so this slice captures the same structure the 1D test would
## have shown, not an arbitrary cut. Reuses pd_wb/pd_nwb already loaded above.

jy_wb = argmin(abs.(pd_wb.y))
jy_nwb = argmin(abs.(pd_nwb.y))
slice(pd, varname, jy) = getdata(pd, varname)[jy, :] 

with_theme(theme_latexfonts(),fontsize = 20) do
    f = Figure(size = (900, 700))

    labels = [(L"h+b", "H"), (L"u_m", "v1"), (L"\alpha_1", "a1"), (L"\alpha_2", "a2")]
    positions = [(1, 1), (1, 2), (2, 1), (2, 2)]

    label_wb = label_nwb = label_b = nothing
    for ((label, varname), pos) in zip(labels, positions)
        ax = Axis(f[pos...], xlabel = L"x", ylabel = label)

        wb_line = lines!(ax, pd_wb.x, slice(pd_wb, varname, jy_wb), linewidth = 2)
        nwb_line = lines!(ax, pd_nwb.x, slice(pd_nwb, varname, jy_nwb), linewidth = 2)

        # Bathymetry as a dashed reference line, h+b panel only: shows where the bump in
        # the lake bed actually is, so you can see by eye whether the surface stays flat over
        # it (WB) or follows it (NWB).
        if varname == "H"
            Makie.ylims!(ax, 1.65, 1.85)

            b_band_min, b_band_max = 1.66, 1.70   # narrow strip near the bottom of the axis
            b_raw = slice(pd_wb, "b", jy_wb)
            b_rescaled = b_band_min .+ b_raw .* (b_band_max - b_band_min)   # b in [0,1] -> band

            b_line = lines!(ax, pd_wb.x, b_rescaled, linewidth = 1.5,
                           linestyle = :dash, color = :gray)
            label_b === nothing && (label_b = b_line)
        end

        if label_wb === nothing
            label_wb, label_nwb = wb_line, nwb_line
        end
    end

    Legend(f[3, 1:2], [label_wb, label_nwb, label_b], ["WB", "NWB", "b"], labelsize = 20,
          orientation = :horizontal)

    save("Figure4_1D_slice.pdf", f)
end

println("Saved Figure4_1D_slice.pdf")

###############################################################################
## Figure: entropy over time and well-balanced error over time

with_theme(theme_latexfonts(),fontsize = 20) do
    f = Figure(size = (800, 350))
    ax_left = Axis(f[1, 1], xlabel = "t",
                   ylabel = L"\frac{1}{|\Omega|}\int_{\Omega} \mathbb{E}(t) \,\text{d}x",
                   xlabelsize = 20, ylabelsize = 15)
    ax_right = Axis(f[1, 2], xlabel = "t",
                    ylabel = L"\frac{1}{|\Omega|}\int_{\Omega} |h(t) - h(t_0)| \,\text{d}x",
                    xlabelsize = 20, ylabelsize = 15,
                    yscale = log10)

    label_wb = lines!(ax_left, df_wb.time, df_wb.entropy, linewidth = 2)
    label_nwb = lines!(ax_left, df_nwb.time, df_nwb.entropy, linewidth = 2)

    lines!(ax_right, df_wb.time, df_wb.var"|H0-(h+b)|", linewidth = 2)
    lines!(ax_right, df_nwb.time, df_nwb.var"|H0-(h+b)|", linewidth = 2)

    legend = Legend(f[2, 1:2], [label_wb, label_nwb], ["WB", "NWB"], labelsize = 20)

    for ax in (ax_left, ax_right)
        Makie.xlims!(ax, (0.0, 8000.0))
        ax.xticklabelsize = 15
        ax.yticklabelsize = 15
    end

    Makie.ylims!(ax_right, (1e-16, 1e1))

    legend.orientation = :horizontal

    save("Figure5_2D.pdf", f)
end

println("Saved Figure5_2D.pdf")
println("Done. Figure4_2D.pdf, Figure4_1D_slice.pdf, Figure5_2D.pdf, both cases loaded ",
       "from disk, no re-simulation needed.")