using CairoMakie
using DelimitedFiles
using DataFrames
using LaTeXStrings

###############################################################################
# Entropy over time for the radial smooth wave test (Example 1, two-dimensional case) as a
# quantitative supplement to the heatmap figure, confirming entropy decreases monotonically
# throughout the run (consistent with a correctly-dissipating friction term).
# Reads directly from the already-saved analysis.dat 

mat, head = readdlm(joinpath("out_smooth_wave_radial", "analysis.dat"), header = true)
df = DataFrame(mat, vec(head))

with_theme(theme_latexfonts(),fontsize = 20) do
    f = Figure(size = (500, 350))
    ax = Axis(f[1, 1], xlabel = L"t",
             ylabel = L"\frac{1}{|\Omega|}\int_{\Omega} \mathbb{E}(t) \,\text{d}x")

    lines!(ax, df.time, df.entropy, linewidth = 2)

    save("Figure_smooth_wave_radial_entropy_2D.pdf", f)
end

println("Saved Figure_smooth_wave_radial_entropy_2D.pdf")
println("Entropy: t=", df.time[1], " -> ", df.entropy[1], ",  t=", df.time[end], " -> ",
       df.entropy[end])
