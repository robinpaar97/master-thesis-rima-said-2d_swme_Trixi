using Trixi
using CairoMakie
using LaTeXStrings
using Glob
using HDF5
using Printf
using StaticArrays: SVector

include("../src/main.jl")    

###############################################################################
# Compares SWME against the exact (x,y)-varying hydrostatic Euler solution, see
# setup_hydrostatic_euler_xy_2d.jl for the full derivation. Genuinely 2D (unlike
# plot_hydrostatic_euler_comparison_2d.jl's 1D slices), so this shows 2D heatmaps at a few
# times plus a max-error-over-time curve, matching the dam break figures' style.

setup_path = joinpath(@__DIR__, "..", "examples", "setup_hydrostatic_euler_xy_2d.jl")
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

getdata(pd, varname) = (s = pd[varname]; s.plot_data.data[s.variable_id])

# Generic surface velocity for either direction: u_m/v_m + sum_i moment_i*(-1)^i, for however
# many moments this equations struct has
function u_surface_swme(pd)
    result = copy(getdata(pd, "v1"))
    for i in 1:equations.n_moments
        result .+= (-1.0)^i .* getdata(pd, "a$i")
    end
    return result
end

function v_surface_swme(pd)
    result = copy(getdata(pd, "v2"))
    for i in 1:equations.n_moments
        result .+= (-1.0)^i .* getdata(pd, "c$i")
    end
    return result
end

# Exact reference fields (constant in time, true solution is stationary)
function H_exact(x1, x2)
    xi = HE2_ALPHA1 * x1 + HE2_ALPHA2 * x2
    H0 = H0_profile_xy(xi)
    return H0 + zb_profile_xy(x1, x2, equations.gravity)
end
function u_surface_exact(x1, x2)
    xi = HE2_ALPHA1 * x1 + HE2_ALPHA2 * x2
    H = H0_profile_xy(xi)
    return (HE2_ALPHA1 * HE2_BETA / sin(HE2_BETA * H)) * cos(HE2_BETA * H)
end
function v_surface_exact(x1, x2)
    xi = HE2_ALPHA1 * x1 + HE2_ALPHA2 * x2
    H = H0_profile_xy(xi)
    return (HE2_ALPHA2 * HE2_BETA / sin(HE2_BETA * H)) * cos(HE2_BETA * H)
end

solution_files = sort(glob("solution_*.h5", "out_hydrostatic_euler_xy"))
@assert !isempty(solution_files) "No solution_*.h5 found in out_hydrostatic_euler_xy/, did the run finish?"
println("Found $(length(solution_files)) solution files")

n = length(solution_files)
indices = n <= 4 ? collect(1:n) : round.(Int, range(1, n, length = 4))
chosen_files = solution_files[indices]

###############################################################################
## Figure: 2D snapshots of H, u_surface, v_surface at a few times

with_theme(theme_latexfonts(),fontsize = 25) do
    labels = [(L"H", pd -> getdata(pd, "H")), (L"u_{\mathrm{surface}}", u_surface_swme),
             (L"v_{\mathrm{surface}}", v_surface_swme)]
    ncols = length(chosen_files)
    nrows = length(labels)
    f = Figure(size = (300 * ncols, 300 * nrows))

    pds = []
    ts = Float64[]
    for solution_file in chosen_files
        u_cons_ode, t = load_solution_as_conservative(semi, solution_file)
        push!(pds, PlotData2D(u_cons_ode, semi))
        push!(ts, t)
    end

    for (row, (label, fn)) in enumerate(labels)
        row_data = [copy(fn(pd)) for pd in pds]
        clims = (minimum(minimum.(row_data)), maximum(maximum.(row_data)))
        if clims[1] == clims[2]
            clims = (clims[1] - 1e-10, clims[2] + 1e-10)
        end

        local hm
        for (col, (pd, t, data)) in enumerate(zip(pds, ts, row_data))
            ax = Axis(f[row, col], xlabel = L"x", ylabel = L"y",
                     title = row == 1 ? @sprintf("t=%.2f", t) : "",
                     aspect = DataAspect(),
                    xticklabelsize = 20, yticklabelsize = 20)
            hm = heatmap!(ax, pd.x, pd.y, data', colorrange = clims, rasterize = 4)
        end
        Colorbar(f[row, ncols + 1], hm, label = label)
    end

    save("Figure_hydrostatic_euler_xy_comparison_2D.pdf", f)
end

println("Saved Figure_hydrostatic_euler_xy_comparison_2D.pdf")

###############################################################################
## Figure: max error over time

errors_H = Float64[]
errors_u = Float64[]
errors_v = Float64[]
times = Float64[]

for solution_file in solution_files
    u_cons_ode, t = load_solution_as_conservative(semi, solution_file)
    pd = PlotData2D(u_cons_ode, semi)

    H_data = getdata(pd, "H")
    u_data = u_surface_swme(pd)
    v_data = v_surface_swme(pd)

    # pd.x, pd.y are 1D axis coordinates, data is [y_index, x_index], build the matching
    # exact-value grid the same shape as the data for a direct comparison
    H_ex = [H_exact(x1, x2) for x2 in pd.y, x1 in pd.x]
    u_ex = [u_surface_exact(x1, x2) for x2 in pd.y, x1 in pd.x]
    v_ex = [v_surface_exact(x1, x2) for x2 in pd.y, x1 in pd.x]

    push!(errors_H, maximum(abs.(H_data .- H_ex)))
    push!(errors_u, maximum(abs.(u_data .- u_ex)))
    push!(errors_v, maximum(abs.(v_data .- v_ex)))
    push!(times, t)
end

with_theme(theme_latexfonts(),fontsize = 20) do
    f = Figure(size = (700, 350))
    ax = Axis(f[1, 1], xlabel = L"t", ylabel = "max error", yscale = log10)

    l1 = lines!(ax, times, errors_H, linewidth = 2)
    l2 = lines!(ax, times, errors_u, linewidth = 2)
    l3 = lines!(ax, times, errors_v, linewidth = 2)

    Legend(f[1, 2], [l1, l2, l3], [L"H", L"u_{\mathrm{surface}}", L"v_{\mathrm{surface}}"])

    save("Figure_hydrostatic_euler_xy_error_2D.pdf", f)
end

println("Saved Figure_hydrostatic_euler_xy_error_2D.pdf")
println("Initial errors: H=", errors_H[1], ", u=", errors_u[1], ", v=", errors_v[1])
println("Final errors:   H=", errors_H[end], ", u=", errors_u[end], ", v=", errors_v[end])
