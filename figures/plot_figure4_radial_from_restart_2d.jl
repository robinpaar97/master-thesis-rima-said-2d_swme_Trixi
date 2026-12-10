# using Trixi
# using CairoMakie
# using DataFrames
# using DelimitedFiles
# using LaTeXStrings
# using Glob

# include("../src/main.jl")   # adjust path to match your repo layout

# ###############################################################################
# # WB vs NWB comparison for the genuinely-2D radial lake-at-rest test, loaded entirely from
# # disk. Unlike plot_figure4_from_restart_2d.jl (the x-only test), there is no 1D-slice
# # comparison here -- the true solution genuinely varies in y now, so no single slice would be
# # a faithful representation, and there's no 1D reference to compare against anyway.

# function load_case(output_dir, surface_flux)
#     mat, head = readdlm(joinpath(output_dir, "analysis.dat"), header = true)
#     df = DataFrame(mat, vec(head))

#     setup_path = joinpath(@__DIR__, "..", "examples", "setup_stone_throw_radial_2d.jl")
#     trixi_include(setup_path,
#                  surface_flux = surface_flux)

#     restart_files = sort(glob("restart_*.h5", output_dir))
#     @assert !isempty(restart_files) "No restart_*.h5 found in $output_dir -- did that run finish with SaveRestartCallback active?"
#     restart_file = restart_files[end]
#     println("Loading: ", restart_file)

#     u_ode = Trixi.load_restart_file(semi, restart_file)
#     pd = PlotData2D(u_ode, semi)

#     nvars = Trixi.nvariables(equations)
#     wb_error = maximum(abs.(1.75 .- u_ode[1:nvars:end] .- u_ode[nvars:nvars:end]))

#     return pd, df, wb_error
# end

# wb_flux = (FluxPlusDissipation(flux_ec,
#                                DissipationLaxFriedrichsEntropyVariables(Trixi.max_abs_speed)),
#           flux_nonconservative_ec)
# nwb_flux = (FluxPlusDissipation(flux_ec,
#                                 DissipationLocalLaxFriedrichs(Trixi.max_abs_speed)),
#            flux_nonconservative_ec)

# pd_wb, df_wb, wb_error = load_case("out_wb_radial", wb_flux)
# pd_nwb, df_nwb, nwb_error = load_case("out_nwb_radial", nwb_flux)

# println("Maximum node-wise lake-at-rest error (WB): ", wb_error)
# println("Maximum node-wise lake-at-rest error (NWB): ", nwb_error)

# # `pd["varname"]` returns a Trixi.PlotDataSeries wrapper -- unwrap to the raw matrix.
# getdata(pd, varname) = (s = pd[varname]; s.plot_data.data[s.variable_id])

# ###############################################################################
# ## Figure: 2D heatmaps of H=h+b, v1, v2, alpha1 for WB vs NWB at final time -- this is now the
# ## PRIMARY result for this test (not a secondary check), since the perturbation is genuinely
# ## radial: look for actual circular/ring structure in NWB that a 1D-style test could never show.

# sizelblx = 20
# sizelbly = 20

# with_theme(theme_latexfonts()) do
#     # Each row's height, not the column width, was capping how big the square (DataAspect())
#     # heatmap panels could grow, leaving the leftover column width as wasted white space.
#     # Height raised substantially so each row has enough room for the panels to fill most of
#     # their allocated column width instead.
#     f = Figure(size = (1100, 1200))

#     # NOTE: label * " (WB)" previously concatenated a LaTeXString with a plain string via *,
#     # which silently drops the LaTeXString type and produces a plain String -- Makie then had
#     # no way to know this should render as math, so it showed the raw "$H$" text literally
#     # instead. Fixed by keeping the raw LaTeX source (no L"" wrapper) and building the full
#     # title, "(WB)"/"(NWB)" included, as a single L-string via interpolation.
#     labels = [("H", "H"), ("u_m", "v1"), ("v_m", "v2"), ("\\alpha_1", "a1")]

#     axes_wb = Axis[]
#     axes_nwb = Axis[]

#     for (row, (label, varname)) in enumerate(labels)
#         ax_wb = Axis(f[row, 1], xlabel = L"x", ylabel = L"y",
#                     title = L"%$label \text{ (WB)}", xlabelsize = sizelblx, ylabelsize = sizelbly,
#                     aspect = DataAspect())
#         ax_nwb = Axis(f[row, 2], xlabel = L"x", ylabel = L"y",
#                      title = L"%$label \text{ (NWB)}", xlabelsize = sizelblx, ylabelsize = sizelbly,
#                      aspect = DataAspect())

#         data_wb = getdata(pd_wb, varname)
#         data_nwb = getdata(pd_nwb, varname)

#         clims = (min(minimum(data_wb), minimum(data_nwb)),
#                 max(maximum(data_wb), maximum(data_nwb)))
#         if clims[1] == clims[2]
#             clims = (clims[1] - 1e-10, clims[2] + 1e-10)
#         end

#         # data is [y_index, x_index] (confirmed empirically); Makie's heatmap!(xs,ys,data)
#         # expects [x_index, y_index] -- transpose corrects it, same fix as the x-only test.
#         hm_wb = heatmap!(ax_wb, pd_wb.x, pd_wb.y, data_wb', colorrange = clims, rasterize = 4)
#         heatmap!(ax_nwb, pd_nwb.x, pd_nwb.y, data_nwb', colorrange = clims, rasterize = 4)
#         # rasterize=4: see plot_dam_break_from_solution_2d.jl's comment for why -- same fix,
#         # this figure has 8 heatmap panels (4 rows x WB/NWB) which was likely bloating the PDF
#         # the same way
#         Colorbar(f[row, 3], hm_wb)

#         push!(axes_wb, ax_wb)
#         push!(axes_nwb, ax_nwb)
#     end

#     for ax in vcat(axes_wb, axes_nwb)
#         ax.xticklabelsize = 15
#         ax.yticklabelsize = 15
#     end

#     # Narrow colorbar column so it doesn't eat into the width that should go to the two
#     # square heatmap columns, and tight gaps so the panels sit close together rather than
#     # spread across the leftover width.
#     colsize!(f.layout, 3, Relative(0.06))
#     colgap!(f.layout, 10)
#     rowgap!(f.layout, 10)

#     save("Figure4_radial_2D.pdf", f)
# end

# println("Saved Figure4_radial_2D.pdf")

# ###############################################################################
# ## Figure: entropy over time and well-balanced error over time -- same diagnostic as the
# ## x-only test, still meaningful regardless of perturbation shape

# with_theme(theme_latexfonts()) do
#     f = Figure(size = (800, 350))
#     ax_left = Axis(f[1, 1], xlabel = "t",
#                    ylabel = L"\frac{1}{|\Omega|}\int_{\Omega} \mathbb{E}(t) \,\text{d}x",
#                    xlabelsize = 20, ylabelsize = 15)
#     ax_right = Axis(f[1, 2], xlabel = "t",
#                     ylabel = L"\frac{1}{|\Omega|}\int_{\Omega} |h(t) - h(t_0)| \,\text{d}x",
#                     xlabelsize = 20, ylabelsize = 15,
#                     yscale = log10)

#     label_wb = lines!(ax_left, df_wb.time, df_wb.entropy, linewidth = 2)
#     label_nwb = lines!(ax_left, df_nwb.time, df_nwb.entropy, linewidth = 2)

#     lines!(ax_right, df_wb.time, df_wb.var"|H0-(h+b)|", linewidth = 2)
#     lines!(ax_right, df_nwb.time, df_nwb.var"|H0-(h+b)|", linewidth = 2)

#     legend = Legend(f[2, 1:2], [label_wb, label_nwb], ["WB", "NWB"], labelsize = 20)

#     for ax in (ax_left, ax_right)
#         Makie.xlims!(ax, (0.0, 8000.0))
#         ax.xticklabelsize = 15
#         ax.yticklabelsize = 15
#     end

#     Makie.ylims!(ax_right, (1e-16, 1e1))

#     legend.orientation = :horizontal

#     save("Figure5_radial_2D.pdf", f)
# end

# println("Saved Figure5_radial_2D.pdf")
# println("Done -- Figure4_radial_2D.pdf, Figure5_radial_2D.pdf, both cases loaded from disk, ",
#        "no re-simulation needed.")

using Trixi
using CairoMakie
using DataFrames
using DelimitedFiles
using LaTeXStrings
using Glob

include("../src/main.jl")   # adjust path to match your repo layout

###############################################################################
# WB vs NWB comparison for the genuinely-2D radial lake-at-rest test, loaded entirely from
# disk. Unlike plot_figure4_from_restart_2d.jl (the x-only test), there is no 1D-slice
# comparison here -- the true solution genuinely varies in y now, so no single slice would be
# a faithful representation, and there's no 1D reference to compare against anyway.

function load_case(output_dir, surface_flux)
    mat, head = readdlm(joinpath(output_dir, "analysis.dat"), header = true)
    df = DataFrame(mat, vec(head))

    setup_path = joinpath(@__DIR__, "..", "examples", "setup_stone_throw_radial_2d.jl")
    trixi_include(setup_path,
                 surface_flux = surface_flux)

    restart_files = sort(glob("restart_*.h5", output_dir))
    @assert !isempty(restart_files) "No restart_*.h5 found in $output_dir -- did that run finish with SaveRestartCallback active?"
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

pd_wb, df_wb, wb_error = load_case("out_wb_radial", wb_flux)
pd_nwb, df_nwb, nwb_error = load_case("out_nwb_radial", nwb_flux)

println("Maximum node-wise lake-at-rest error (WB): ", wb_error)
println("Maximum node-wise lake-at-rest error (NWB): ", nwb_error)

# `pd["varname"]` returns a Trixi.PlotDataSeries wrapper -- unwrap to the raw matrix.
getdata(pd, varname) = (s = pd[varname]; s.plot_data.data[s.variable_id])

###############################################################################
## Figure: 2D heatmaps of H=h+b, v1, v2, alpha1 for WB vs NWB at final time -- this is now the
## PRIMARY result for this test (not a secondary check), since the perturbation is genuinely
## radial: look for actual circular/ring structure in NWB that a 1D-style test could never show.

sizelblx = 20
sizelbly = 20

with_theme(theme_latexfonts(),fontsize = 25) do
    # Each row's height, not the column width, was capping how big the square (DataAspect())
    # heatmap panels could grow, leaving the leftover column width as wasted white space.
    # Height raised substantially so each row has enough room for the panels to fill most of
    # their allocated column width instead.
    f = Figure(size = (1100, 1600))

    # Variable name now lives on the Colorbar instead of the per-axis title -- rendered
    # vertically to the right of each row's color scale, in big, clear text -- same style as
    # plot_dam_break_from_solution_2d.jl's `Colorbar(f[row, ncols+1], hm, label = label)`. The
    # WB/NWB distinction becomes a column header on row 1 only (same pattern that script uses
    # for its per-column time labels), rather than repeating "(WB)"/"(NWB)" in every row's title.
    labels = [(L"H", "H"), (L"u_m", "v1"), (L"v_m", "v2"), (L"\alpha_1", "a1")]
    sizelabelcb = 30   # colorbar (variable name) label size -- big & clear, as requested

    axes_wb = Axis[]
    axes_nwb = Axis[]

    for (row, (label, varname)) in enumerate(labels)
        ax_wb = Axis(f[row, 1], xlabel = L"x", ylabel = L"y",
                    title = row == 1 ? L"\text{WB}" : "",
                    titlesize = 24, xlabelsize = sizelblx, ylabelsize = sizelbly,
                    aspect = DataAspect())
        ax_nwb = Axis(f[row, 2], xlabel = L"x", ylabel = L"y",
                     title = row == 1 ? L"\text{NWB}" : "",
                     titlesize = 24, xlabelsize = sizelblx, ylabelsize = sizelbly,
                     aspect = DataAspect())

        data_wb = getdata(pd_wb, varname)
        data_nwb = getdata(pd_nwb, varname)

        clims = (min(minimum(data_wb), minimum(data_nwb)),
                max(maximum(data_wb), maximum(data_nwb)))
        if clims[1] == clims[2]
            clims = (clims[1] - 1e-10, clims[2] + 1e-10)
        end

        # data is [y_index, x_index] (confirmed empirically); Makie's heatmap!(xs,ys,data)
        # expects [x_index, y_index] -- transpose corrects it, same fix as the x-only test.
        hm_wb = heatmap!(ax_wb, pd_wb.x, pd_wb.y, data_wb', colorrange = clims, rasterize = 4)
        heatmap!(ax_nwb, pd_nwb.x, pd_nwb.y, data_nwb', colorrange = clims, rasterize = 4)
        # rasterize=4: see plot_dam_break_from_solution_2d.jl's comment for why -- same fix,
        # this figure has 8 heatmap panels (4 rows x WB/NWB) which was likely bloating the PDF
        # the same way
        Colorbar(f[row, 3], hm_wb, label = label, labelsize = sizelabelcb)

        push!(axes_wb, ax_wb)
        push!(axes_nwb, ax_nwb)
    end

    for ax in vcat(axes_wb, axes_nwb)
        ax.xticklabelsize = 15
        ax.yticklabelsize = 15
    end

    # Narrow colorbar column so it doesn't eat into the width that should go to the two
    # square heatmap columns, and tight gaps so the panels sit close together rather than
    # spread across the leftover width.
    colsize!(f.layout, 3, Relative(0.06))
    colgap!(f.layout, 10)
    rowgap!(f.layout, 10)

    save("Figure4_radial_2D.pdf", f)
end

println("Saved Figure4_radial_2D.pdf")

###############################################################################
## Figure: entropy over time and well-balanced error over time -- same diagnostic as the
## x-only test, still meaningful regardless of perturbation shape

with_theme(theme_latexfonts()) do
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

    save("Figure5_radial_2D.pdf", f)
end

println("Saved Figure5_radial_2D.pdf")
println("Done -- Figure4_radial_2D.pdf, Figure5_radial_2D.pdf, both cases loaded from disk, ",
       "no re-simulation needed.")