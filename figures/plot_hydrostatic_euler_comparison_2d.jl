using Trixi
using CairoMakie
using LaTeXStrings
using Glob
using HDF5
using Printf
using StaticArrays: SVector

include("../src/main.jl")  

###############################################################################
# Compares SWME's own surface quantities (H, and u_m + sum_i alpha_i*(-1)^i using the
# phi_i(1)=(-1)^i identity) against the exact stationary hydrostatic Euler solution, see
# setup_hydrostatic_euler_2d.jl for the full derivation. Since the exact solution is
# stationary, the reference values below are constant in time so any visible drift in SWME's
# own curves over the panels is a direct measure of how well the discrete scheme preserves
# this genuinely non-trivial (velocity-bearing) steady state.
#
# Loads solution_*.h5 (primitive variables) rather than restart files 

setup_path = joinpath(@__DIR__, "..", "examples", "setup_hydrostatic_euler_2d.jl")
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

slice_at_y0(pd, varname) = (jy = argmin(abs.(pd.y .- 0.5)); getdata(pd, varname)[jy, :])

# Exact surface velocity: u_exact_profile(x, xi=1) with beta*H*xi = beta*H
u_surface_exact(x1) = (HE_ALPHA * HE_BETA / sin(HE_BETA * H0_profile(x1))) * cos(HE_BETA * H0_profile(x1))

solution_files = sort(glob("solution_*.h5", "out_hydrostatic_euler"))
@assert !isempty(solution_files) "No solution_*.h5 found in out_hydrostatic_euler/, did the run finish?"
println("Found $(length(solution_files)) solution files")

n = length(solution_files)
indices = n <= 4 ? collect(1:n) : round.(Int, range(1, n, length = 4))
chosen_files = solution_files[indices]

###############################################################################
## Figure: H and surface velocity vs x, at a few times, overlaid with the (constant) exact
## reference curve

# Generic surface velocity: u_m + sum_i alpha_i*(-1)^i, for however many moments this
# equations struct actually has 
function u_surface_swme(pd)
    result = copy(slice_at_y0(pd, "v1"))
    for i in 1:equations.n_moments
        result .+= (-1.0)^i .* slice_at_y0(pd, "a$i")
    end
    return result
end

with_theme(theme_latexfonts(),fontsize = 20) do
    f = Figure(size = (1000, 700))

    ax_H = Axis(f[1, 1], xlabel = L"x", ylabel = L"H = h+b",
               title = "Total water height")
    ax_u = Axis(f[2, 1], xlabel = L"x", ylabel = L"u_{\mathrm{surface}}",
               title = "Surface velocity")

    colors = Makie.wong_colors()
    labels = String[]

    for (i, solution_file) in enumerate(chosen_files)
        u_cons_ode, t = load_solution_as_conservative(semi, solution_file)
        pd = PlotData2D(u_cons_ode, semi)

        H_slice = slice_at_y0(pd, "H")

        lines!(ax_H, pd.x, H_slice, color = colors[i], linewidth = 2)
        lines!(ax_u, pd.x, u_surface_swme(pd), color = colors[i], linewidth = 2)
        push!(labels, @sprintf("t=%.2f", t))
    end

    # Exact reference curves (constant in time)
    xs_ref = range(0.0, 1.0, length = 200)
    # Reference is eta=H0+zb (the actual free surface position) 
    eta_ref = [H0_profile(x1) + zb_profile(x1, equations.gravity) for x1 in xs_ref]
    lines!(ax_H, xs_ref, eta_ref, color = :black, linestyle = :dash, linewidth = 2)
    lines!(ax_u, xs_ref, u_surface_exact.(xs_ref), color = :black, linestyle = :dash,
          linewidth = 2)

    Legend(f[3, 1], [[LineElement(color = colors[i], linewidth = 2) for i in 1:length(chosen_files)]...,
                    LineElement(color = :black, linestyle = :dash, linewidth = 2)],
          [labels..., "exact"], orientation = :horizontal, labelsize = 16)

    save("Figure_hydrostatic_euler_comparison_2D.pdf", f)
end

println("Saved Figure_hydrostatic_euler_comparison_2D.pdf")

###############################################################################
## Figure: max error over time, to see directly whether SWME drifts away from the exact
## stationary state as the simulation proceeds

errors_H = Float64[]
errors_u = Float64[]
times = Float64[]

for solution_file in solution_files
    u_cons_ode, t = load_solution_as_conservative(semi, solution_file)
    pd = PlotData2D(u_cons_ode, semi)

    H_slice = slice_at_y0(pd, "H")

    H_exact_vals = [H0_profile(x1) + zb_profile(x1, equations.gravity) for x1 in pd.x]
    u_exact_vals = u_surface_exact.(pd.x)

    push!(errors_H, maximum(abs.(H_slice .- H_exact_vals)))
    push!(errors_u, maximum(abs.(u_surface_swme(pd) .- u_exact_vals)))
    push!(times, t)
end

with_theme(theme_latexfonts(),fontsize = 20) do
    f = Figure(size = (700, 350))
    ax = Axis(f[1, 1], xlabel = L"t", ylabel = "max error", yscale = log10)

    l1 = lines!(ax, times, errors_H, linewidth = 2)
    l2 = lines!(ax, times, errors_u, linewidth = 2)

    Legend(f[1, 2], [l1, l2], [L"H", L"u_{\mathrm{surface}}"])

    save("Figure_hydrostatic_euler_error_2D.pdf", f)
end

println("Saved Figure_hydrostatic_euler_error_2D.pdf")
println("Initial errors: H=", errors_H[1], ", u_surface=", errors_u[1])
println("Final errors:   H=", errors_H[end], ", u_surface=", errors_u[end])