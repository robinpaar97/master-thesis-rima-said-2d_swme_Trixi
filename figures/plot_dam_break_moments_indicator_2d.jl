using Trixi
using CairoMakie
using LaTeXStrings
using Glob
using HDF5
using Printf
using StaticArrays: SVector

include("../src/main.jl")    

###############################################################################
# Diagnostic check: does the fine ringing seen in alpha_2 near the shock (Figure
# fig:ex5_moments, t=0.5) correlate with low values of the shock-capturing indicator, i.e.
# regions where the scheme is running in pure high-order DG mode rather than blending in the
# more diffusive finite-volume part? The indicator is built from u_m and v_m alone (see
# setup_dam_break_moments_2d.jl), so it has no direct way to detect sharp structure specific
# to the moment variables so if the ringing lines up with alpha regions, that would support
# the hypothesis raised in the Results section of the thesis, or point to other causes.
#
# The indicator's per-element blending value is already saved in every solution_*.h5 file
# under element_variables_1 ( name attribute "indicator_shock_capturing").
#
# Unlike variables_$v (one value per node, shape nx*ny*nelements), element_variables_1 is one
# value per element. To plot it on the same grid as alpha_2, each element's single value is
# broadcast across all nodes within that element, then run through the same PlotData2D
# machinery rather than hand-rolling separate plotting code for element-wise data.

setup_path = joinpath(@__DIR__, "..", "examples", "setup_dam_break_moments_2d.jl")
trixi_include(setup_path)

function load_solution_as_conservative(semi, solution_file)
    mesh, equations, dg, cache = Trixi.mesh_equations_solver_cache(semi)
    nvars = Trixi.nvariables(equations)

    u_prim_ode = Trixi.allocate_coefficients(mesh, equations, dg, cache)
    u_prim = Trixi.wrap_array_native(u_prim_ode, mesh, equations, dg, cache)

    t = h5open(solution_file, "r") do file
        for v in 1:nvars
            raw = read(file["variables_$v"])
            dest = view(u_prim, v, :, :, :)
            copyto!(dest, reshape(raw, size(dest)))
        end
        HDF5.attributes(file)["time"][]
    end

    u_cons_ode = similar(u_prim_ode)
    u_cons = Trixi.wrap_array_native(u_cons_ode, mesh, equations, dg, cache)
    for idx in CartesianIndices(size(u_prim)[2:end])
        prim_state = SVector{nvars}(u_prim[:, idx])
        u_cons[:, idx] = Trixi.prim2cons(prim_state, equations)
    end

    return u_cons_ode, t
end

# Loads the per-element indicator value and broadcasts it onto the same (nx,ny,nelements)
# node layout as the ordinary variables, using a fake conservative state (h=indicator, b=0,
# everything else 0) so PlotData2D's existing machinery can be reused directly.
function load_indicator_as_H(semi, solution_file)
    mesh, equations, dg, cache = Trixi.mesh_equations_solver_cache(semi)
    nvars = Trixi.nvariables(equations)

    indicator_per_element = h5open(solution_file, "r") do file
        read(file["element_variables_1"])
    end

    u_fake_ode = Trixi.allocate_coefficients(mesh, equations, dg, cache)
    fill!(u_fake_ode, 0.0)
    u_fake = Trixi.wrap_array_native(u_fake_ode, mesh, equations, dg, cache)
    for e in 1:length(indicator_per_element)
        u_fake[1, :, :, e] .= indicator_per_element[e]   # h slot, b (last slot) stays 0, so
                                                         # H = h + b = indicator value exactly
    end

    return u_fake_ode
end

getdata(pd, varname) = (s = pd[varname]; s.plot_data.data[s.variable_id])

solution_files = sort(glob("solution_*.h5", "out_dam_break_moments"))
@assert !isempty(solution_files) "No solution_*.h5 found in out_dam_break_moments/, did the run finish?"

n = length(solution_files)
indices = n <= 4 ? collect(1:n) : round.(Int, range(1, n, length = 4))
chosen_files = solution_files[indices]

with_theme(theme_latexfonts(),fontsize = 25) do
    ncols = length(chosen_files)
    f = Figure(size = (300 * ncols, 600))

    ax_top = Axis[]
    ax_bot = Axis[]

    data_a2 = []
    data_ind = []
    ts = Float64[]
    pds = []

    for solution_file in chosen_files
        u_cons_ode, t = load_solution_as_conservative(semi, solution_file)
        pd = PlotData2D(u_cons_ode, semi)
        push!(pds, pd)
        push!(data_a2, copy(getdata(pd, "a2")))

        u_fake_ode = load_indicator_as_H(semi, solution_file)
        pd_ind = PlotData2D(u_fake_ode, semi)
        push!(data_ind, copy(getdata(pd_ind, "H")))

        push!(ts, t)
    end

    clims_a2 = (minimum(minimum.(data_a2)), maximum(maximum.(data_a2)))
    clims_ind = (0.0, 0.5)   # indicator's own natural range (alpha_min to alpha_max)

    local hm_a2, hm_ind
    for (col, (pd, t)) in enumerate(zip(pds, ts))
        ax1 = Axis(f[1, col], xlabel = L"x", ylabel = L"y",
                  title = @sprintf("t=%.2f", t), aspect = DataAspect(),
                    xticklabelsize = 20, yticklabelsize = 20)
        hm_a2 = heatmap!(ax1, pd.x, pd.y, data_a2[col]', colorrange = clims_a2, rasterize = 4)
        push!(ax_top, ax1)

        ax2 = Axis(f[2, col], xlabel = L"x", ylabel = L"y", aspect = DataAspect())
        hm_ind = heatmap!(ax2, pd.x, pd.y, data_ind[col]', colorrange = clims_ind, rasterize = 4)
        push!(ax_bot, ax2)
    end

    Colorbar(f[1, ncols + 1], hm_a2, label = L"\alpha_2")
    Colorbar(f[2, ncols + 1], hm_ind, label = "indicator")

    save("Figure_dam_break_moments_indicator_2D.pdf", f)
end

println("Saved Figure_dam_break_moments_indicator_2D.pdf")
