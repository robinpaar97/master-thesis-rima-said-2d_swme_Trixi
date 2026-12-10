using Trixi
using CairoMakie
using LaTeXStrings
using Glob
using HDF5
using Printf
using StaticArrays: SVector

include("../src/main.jl") 

###############################################################################
# Multiple time snapshots of the radial smooth wave, in one figure. built from solution_*.h5 files
# (saved frequently throughout the run by SaveSolutionCallback) rather than restart files.
#
# IMPORTANT: solution_*.h5 files store PRIMITIVE variables by default (Trixi's
# SaveSolutionCallback default is solution_variables=cons2prim), unlike restart_*.h5, which
# always stores conservative variables. Trixi.load_restart_file cannot be reused directly here
# so a separate loader is needed. load_solution_as_conservative below replicates
# load_restart_file's read/wrap logic, but reads the primitive-named data and converts each
# node's state to conservative via prim2cons before handing it to PlotData2D.


setup_path = joinpath(@__DIR__, "..", "examples", "setup_smooth_wave_radial_2d.jl")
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

solution_files = sort(glob("solution_*.h5", "out_smooth_wave_radial"))
@assert !isempty(solution_files) "No solution_*.h5 found in out_smooth_wave_radial/, did the run finish?"
println("Found $(length(solution_files)) solution files")

# Pick up to 4 representative snapshots spread across the run (first, ~1/3, ~2/3, last)
n = length(solution_files)
indices = n <= 4 ? collect(1:n) : round.(Int, range(1, n, length = 4))
chosen_files = solution_files[indices]

getdata(pd, varname) = (s = pd[varname]; s.plot_data.data[s.variable_id])

# Load every chosen snapshot once up front (not once per variable). also lets us compute a
# shared color range per variable, across all time snapshots, before plotting anything
pds = []
ts = Float64[]
for solution_file in chosen_files
    u_cons_ode, t = load_solution_as_conservative(semi, solution_file)
    push!(pds, PlotData2D(u_cons_ode, semi))
    push!(ts, t)
end

labels = [(L"H", "H"), (L"u_m", "v1"), (L"v_m", "v2"), (L"\alpha_1", "a1")]

with_theme(theme_latexfonts(),fontsize = 25) do
    ncols = length(chosen_files)
    nrows = length(labels)
    f = Figure(size = (300 * ncols, 300 * nrows))

    for (row, (label, varname)) in enumerate(labels)
        # Shared color range for this variable, across all time snapshots. computed once
        # per row, not per panel, so every column in a row is directly comparable
        row_data = [copy(getdata(pd, varname)) for pd in pds]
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
            # data is [y_index, x_index] (confirmed empirically for this equations code);
            # Makie's heatmap!(xs,ys,data) expects [x_index, y_index] -- transpose corrects it.

            # Makie's heatmap!(xs,ys,data) expects [x_index, y_index] so transpose corrects it.
            hm = heatmap!(ax, pd.x, pd.y, data', colorrange = clims, rasterize = 4)        
            # rasterize=4: makes the PDF smaller and faster to render, while keeping axes/labels/text sharp vector graphics.

        end
        Colorbar(f[row, ncols + 1], hm, label = label)
    end

    save("Figure_smooth_wave_radial_2D.pdf", f)
end

println("Saved Figure_smooth_wave_radial_2D.pdf (", length(chosen_files), " of ", n, " snapshots, ",
       length(labels), " variables)")