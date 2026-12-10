using DelimitedFiles
using CairoMakie
using LaTeXStrings
using Printf

###############################################################################
# plots the SWME accuracy test results, K=2^4 through 2^10 (7 resolutions). works with 
# however many iterations are saved so far, doesn't require the full run to have finished.

results_file = joinpath(@__DIR__, "convergence_results_nonlinear.csv")


@assert isfile(results_file) "No $results_file found."

data, header = readdlm(results_file, ',', header = true)
header = vec(header)
iterations = size(data, 1)
@assert iterations>=2 "Need at least 2 completed iterations to compute an EOC: only $iterations saved so far."

iters = Int.(data[:, 1])
l2_cols = findall(startswith("l2_"), header)
linf_cols = findall(startswith("linf_"), header)
variablenames = [replace(header[c], "l2_" => "") for c in l2_cols]

l2_errors = data[:, l2_cols]      # rows = iteration, columns = variable
linf_errors = data[:, linf_cols]

eoc_l2 = log.(l2_errors[1:(end - 1), :] ./ l2_errors[2:end, :]) ./ log(2)
eoc_linf = log.(linf_errors[1:(end - 1), :] ./ linf_errors[2:end, :]) ./ log(2)

###############################################################################
# Print table (same layout style as Trixi's own convergence_test output)

for (kind, errors, eocs) in [("l2", l2_errors, eoc_l2), ("linf", linf_errors, eoc_linf)]
    println(kind)
    for v in variablenames
        @printf("%-20s", v)
    end
    println()
    for _ in variablenames
        @printf("%-10s%-10s", "error", "EOC")
    end
    println()

    for j in 1:iterations
        for (k, _) in enumerate(variablenames)
            @printf("%-10.2e", errors[j, k])
            if j == 1
                @printf("%-10s", "-")
            else
                @printf("%-10.2f", eocs[j - 1, k])
            end
        end
        println()
    end

    println("mean EOC: ", [@sprintf("%.2f", sum(eocs[:, k]) / size(eocs, 1))
                           for k in 1:length(variablenames)])
    println("-"^100)
end

###############################################################################
# Log-log plot

Base_level = 4  # K=2^4=16 per direction for the first iteration, then doubled each iteration
                # must match BASE_LEVEL in run_convergence_incremental_nonlinear_2d.jl

varnames_to_plot = ["h", "hv1", "hv2", "ha1", "ha2", "hc1", "hc2"]
legend_labels = [L"h", L"hu_m", L"hv_m", L"h\alpha_1", L"h\alpha_2", L"h\beta_1", L"h\beta_2"]
Ks = 2 .^ (Base_level .+ (iters .- 1))   # base K=16 (iter 1) through last iteration (iter 10 in this case)

with_theme(theme_latexfonts(),fontsize = 20) do
    f = Figure(size = (750, 600))
    ax = Axis(f[1, 1], xlabel = L"K \text{ (elements per direction)}",
             ylabel = L"L^2 \text{ error}",
             xscale = log2, yscale = log10)

    colors = Vector{Any}(Makie.wong_colors())
    colors[2] = :purple   # was too close to hbeta1's orange/red at index 6. overridden to
                          # avoid confusion between the two on a 7-line plot
    labels = Any[]
    for (i, varname) in enumerate(varnames_to_plot)
        col = findfirst(==(varname), variablenames)
        lines!(ax, Ks, l2_errors[:, col], color = colors[i], linewidth = 2)
        push!(labels, LineElement(color = colors[i], linewidth = 2))
    end

    ref_y = l2_errors[1, findfirst(==(varnames_to_plot[1]), variablenames)] .*
           (Ks[1] ./ Ks) .^ 4
    lines!(ax, Ks, ref_y, color = :black, linestyle = :dash, linewidth = 1.5)
    push!(labels, LineElement(color = :black, linestyle = :dash, linewidth = 1.5))

    Legend(f[2, 1], labels, [legend_labels..., L"\mathcal{O}(K^{-4})"], labelsize = 18,
          orientation = :horizontal, nbanks = 2)

    save("Figure_convergence_nonlinear_merged.pdf", f)
end

println("Saved Figure_convergence_nonlinear_merged.pdf (", iterations, " resolutions, K=",
       Ks[1], " through K=", Ks[end], ")")