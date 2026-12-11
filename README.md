# Two-dimensional shallow water moment equations: entropy analysis and entropy stable DG methods

[![License: MIT](https://img.shields.io/badge/License-MIT-success.svg)](https://opensource.org/licenses/MIT)

This reproducibility repository contains the information and code to reproduce the results of the master thesis "Two-dimensional shallow water moment equations: entropy analysis and entropy stable DG methods" (DOI:10.18154/RWTH-2026-11085).

## Installation
1. Install Julia v1.12
2. Download the repository
```
git clone git@github.com:robinpaar97/master-thesis-rima-said-2d_swme_Trixi.git
```
3. Set the working directory to the main folder and instantiate the Julia environment using
```bash
julia --project=. -e 'using Pkg; Pkg.instantiate()'
```

# Reproducing the figures of the numerical results chapter (2D extension)

| Thesis example | Test case | README section |
|---|---|---|
| Example 1, y-independent case | smooth wave, x-only | Figure 1 & 2 |
| Example 1, two-dimensional case | radial smooth wave | Figures 3 & 4 |
| Example 2 | friction entropy dissipation | Figure 5 |
| Example 3 | Convergence /accuracy test (SWLME and SWME) | Figure 6 |
| Example 4, y-independent case | lake-at-rest, x-only | Figures 7 & 8 |
| Example 4, two-dimensional case | lake-at-rest, radial | Figures 9 & 10 |
| Example 5 | circular dam break, two variants | Figures 11 & 12 & 13 |
| Example 6 | hydrostatic Euler comparison | Figures 14 - 17 |

The figure numbers in this README are the figure numbers of the thesis (DOI:10.18154/RWTH-2026-11085). The PDF images written by the
scripts follow a different naming scheme, which has two cases:

- Files called `FigureN_2D.pdf` (N = 1 to 5), and their variants `Figure4_1D_slice.pdf`,
  `Figure4_2D.pdf`, `Figure4_radial_2D.pdf` and `Figure5_radial_2D.pdf`, recreate Figures 1 to 5
  of the 1D paper (by Careaga et al.) in 2D. The number in the file name is the number of the corresponding figure in
  the 1D paper, not the thesis figure number.
- Files with a descriptive name and no number, such as `Figure_dam_break_2D.pdf`, belong to tests
  that have no counterpart figure in the 1D paper.

## File placement

```
2Dcodes/src/               main.jl                     (included by the plotting scripts)

2Dcodes/src/equations/     shallow_water_moments_2d.jl
                           shallow_water_linearized_moments_2d.jl
                           moment_matrices_temp.jl
                           equations_temp.jl

2Dcodes/examples/          setup_smooth_wave_2d.jl
                           elixir_shallowwater_moments_smooth_wave_2d.jl
                           setup_smooth_wave_radial_2d.jl
                           elixir_shallowwater_moments_smooth_wave_radial_2d.jl
                           elixir_shallowwater_linearized_moments_convergence_2d.jl
                           elixir_shallowwater_moments_convergence_2d.jl
                           setup_stone_throw_2d.jl
                           elixir_shallowwater_moments_stone_throw_2d.jl
                           setup_stone_throw_radial_2d.jl
                           elixir_shallowwater_moments_stone_throw_radial_2d.jl
                           setup_dam_break_2d.jl
                           elixir_shallowwater_moments_dam_break_2d.jl
                           setup_dam_break_moments_2d.jl
                           elixir_shallowwater_moments_dam_break_moments_2d.jl
                           setup_hydrostatic_euler_2d.jl
                           elixir_shallowwater_moments_hydrostatic_euler_2d.jl
                           setup_hydrostatic_euler_xy_2d.jl
                           elixir_shallowwater_moments_hydrostatic_euler_xy_2d.jl

2Dcodes/figures/           run_smooth_wave_all_2d.jl                       (Figure 1)
                           plot_figure1_from_restart_2d.jl
                           run_smooth_wave_figure2_all_2d.jl               (Figure 2)
                           plot_figure2_from_restart_2d.jl
                           run_smooth_wave_radial_2d.jl                    (Figures 3 & 4)
                           plot_smooth_wave_radial_from_restart_2d.jl
                           plot_smooth_wave_radial_entropy_2d.jl
                           run_smooth_wave_figure3_all_2d.jl               (Figure 5)
                           plot_figure3_from_saved_2d.jl
                           run_convergence_incremental_2d.jl               (Figure 6)
                           run_convergence_incremental_nonlinear_2d.jl
                           plot_convergence_linear_2d.jl
                           plot_convergence_nonlinear_2d.jl
                           run_both_stone_throw_2d.jl                      (Figures 7 & 8)
                           plot_figure4_from_restart_2d.jl
                           run_both_stone_throw_radial_2d.jl               (Figures 9 & 10)
                           plot_figure4_radial_from_restart_2d.jl
                           run_dam_break_2d.jl                             (Figures 11, 12, 13)
                           plot_dam_break_from_solution_2d.jl
                           run_dam_break_moments_2d.jl
                           plot_dam_break_moments_from_solution_2d.jl
                           plot_dam_break_moments_indicator_2d.jl
                           run_hydrostatic_euler_2d.jl                     (Figures 14 & 15)
                           plot_hydrostatic_euler_comparison_2d.jl
                           run_hydrostatic_euler_xy_2d.jl                  (Figures 16 & 17)
                           plot_hydrostatic_euler_xy_comparison_2d.jl
                           soln10_Euler_HLL2500.dat   <- reference data, needed by Figures 1 & 2
```

## Before running anything

- **Every run script writes to its own output folder.** Never let two different tests share a
  folder. An unrelated run's `AnalysisCallback` will silently overwrite another run's
  `analysis.dat` the moment it starts, permanently losing that data. If you ever add a new run
  script, give it a folder name that does not already exist elsewhere. The folders used are:

  | Example | Output folder(s) |
  |---|---|
  | Example 1, y-independent | `out_p1` to `out_p4` (Figure 1), `out_ref7`, `out_ref8`, `out_ref9` (Figure 2) |
  | Example 1, two-dimensional | `out_smooth_wave_radial` |
  | Example 2 | `out_fig3_ns_<nu>`, `out_fig3_mm_<nu>` |
  | Example 3 | `out_convergence_linear`, `out_convergence_nonlinear` |
  | Example 4, y-independent | `out_wb`, `out_nwb` |
  | Example 4, two-dimensional | `out_wb_radial`, `out_nwb_radial` |
  | Example 5 | `out_dam_break`, `out_dam_break_moments` |
  | Example 6 | `out_hydrostatic_euler`, `out_hydrostatic_euler_xy` |

- **If you change the resolution, the polynomial degree or the number of moments of a test, delete
  that test's output folder before running it again.** Files from the earlier run stay in the
  folder, and the plotting script then either mixes two different meshes or stops with a
  dimension mismatch.
- **Long runs should go in `tmux` or `nohup`**, not a plain interactive session. Several of these
  take hours, and a closed terminal or dropped connection kills the process.
- All "run" scripts only need to be run **once**. All "plot" scripts can be re-run as often as you
  want afterward, in seconds, since they load saved files instead of simulating again.
- The plotting scripts read three kinds of saved files. `restart_*.h5` holds only the final state
  and is used where a single time is shown (Figures 1, 2, 7 to 10). `solution_*.h5` holds many
  snapshots in primitive variables and is used wherever several times appear in one figure
  (Figures 3 and 11 to 17). `analysis.dat` holds the time series written by the analysis callback
  (Figures 4, 5, 8, 10). Some plot scripts still have `restart` in their name but read
  `solution_*.h5`, for example `plot_smooth_wave_radial_from_restart_2d.jl`.

---

## Figures 1 & 2: smooth wave, x-only (Example 1, y-independent case)

Travelling smooth wave with Newtonian slip friction and y-independent data, nonlinear model with
N = 2, g = 1, periodic domain [-1,1]^2, final time t = 2, shock capturing with an indicator built
from the x-momentum. Both figures are compared against the 1D reference solution
`soln10_Euler_HLL2500.dat`, which has to be in `2Dcodes/figures/`.

**Figure 1, varying polynomial degree**

```julia
julia> include("2Dcodes/figures/run_smooth_wave_all_2d.jl")        # once
julia> include("2Dcodes/figures/plot_figure1_from_restart_2d.jl")  # anytime after
```

Produces `Figure1_2D.pdf`. Runs 4 simulations (P = 1, 2, 3, 4) at fixed resolution K = 256 per
direction, matching the 1D paper, into `out_p1/` through `out_p4/`.

**Figure 2, varying mesh resolution**

```julia
julia> include("2Dcodes/figures/run_smooth_wave_figure2_all_2d.jl")   # once
julia> include("2Dcodes/figures/plot_figure2_from_restart_2d.jl")     # anytime after
```

Produces `Figure2_2D.pdf`. Runs 3 simulations at fixed P = 2 with K = 128, 256, 512, matching the
1D paper, into `out_ref7/`, `out_ref8/`, `out_ref9/`. K = 512 in 2D means 512 x 512 elements, so
this is the most expensive of the smooth wave runs.

## Figures 3 & 4: radial smooth wave (Example 1, two-dimensional case)

Same wave and friction as above, but with a radially symmetric wave profile, so both velocity
components and all moments are active. N = 2, P = 2, K = 32 per direction, g = 1, final time t = 2,
shock capturing with the isotropic indicator built from both momentum components. The solution is
saved every dt = 0.02, giving about 100 snapshots.

```julia
julia> include("2Dcodes/figures/run_smooth_wave_radial_2d.jl")                 # once
julia> include("2Dcodes/figures/plot_smooth_wave_radial_from_restart_2d.jl")   # Figure 3
julia> include("2Dcodes/figures/plot_smooth_wave_radial_entropy_2d.jl")        # Figure 4
```

- Figure 3 is `Figure_smooth_wave_radial_2D.pdf`. It shows H, u_m, v_m and alpha_1 (rows) at four
  times (columns), taken as the first, roughly one third, roughly two thirds and last saved file.
- Figure 4 is `Figure_smooth_wave_radial_entropy_2D.pdf`, the total entropy over time, read from
  `analysis.dat`.

The run writes to `out_smooth_wave_radial/`.

## Figure 5: friction entropy dissipation (Example 2)

```julia
julia> include("2Dcodes/figures/run_smooth_wave_figure3_all_2d.jl")   # once, 8 short runs
julia> include("2Dcodes/figures/plot_figure3_from_saved_2d.jl")       # anytime after
```

Produces `Figure3_2D.pdf`, which is thesis Figure 5. Sweeps the friction coefficient
nu = 0.1, 0.2, 0.5, 1.0 across both the Newtonian slip and the Manning friction model (8 runs
total), using the linearized model with N = 2 and g = 9.81 on the same setup as Figures 1 & 2
(K = 256, P = 2, t = 2). The runs write to `out_fig3_ns_<nu>/` and `out_fig3_mm_<nu>/`. This is pure
time series data, so the plot script reads `analysis.dat` directly and no restart files are involved.

## Figure 6: convergence / accuracy test (Example 3)

Manufactured solution on the periodic domain [0, sqrt(2)]^2 with N = 2, P = 3, final time
t = 0.05 and fixed time step dt = 1e-5, so the time error is negligible. The resolution doubles
each iteration, K = 2^l elements per direction. Figure 6 has two panels: the linear model (SWLME)
and the full nonlinear model (SWME), from two separate PDF files placed as subfigures under one
shared caption.

**The drivers save progress after every resolution level.**

```julia
julia> include("2Dcodes/figures/run_convergence_incremental_2d.jl")            # SWLME, once
julia> include("2Dcodes/figures/run_convergence_incremental_nonlinear_2d.jl")  # SWME, once
julia> include("2Dcodes/figures/plot_convergence_linear_2d.jl")                # Figure 6, SWLME panel
julia> include("2Dcodes/figures/plot_convergence_nonlinear_2d.jl")             # Figure 6, SWME panel
```

- The SWLME panel is `Figure_convergence_linear.pdf`.
- The SWME panel is `Figure_convergence_nonlinear_merged.pdf`.
- Both plot scripts also print the L2 and Linf error tables with the convergence rates and their
  mean, which are the numbers in the accuracy tables of the thesis. They work with however many
  iterations are saved, so they can be run on a partial result.
- The simulation output itself goes to `out_convergence_linear/` and `out_convergence_nonlinear/`.

**Data files**

| File | Content |
|---|---|
| `convergence_results.csv` | SWLME, K = 2^4 to 2^9 (6 rows). Read by `plot_convergence_linear_2d.jl`. |
| `convergence_results_nonlinear.csv` | SWME, K = 2^4 to 2^10 (7 rows). Read by `plot_convergence_nonlinear_2d.jl`. |

Each plot script reads its file through `results_file` at the top of the script, and each driver
appends one row per finished level to the same file, so a run and its plot always use the same CSV.

**Changing the resolution range.** The elixirs, the drivers and the plot scripts all start at
K = 2^4 per direction (`initial_refinement_level = 4`, `BASE_LEVEL = 4` and `Base_level = 4`), and
`ITERATIONS` sets how many levels are run, so the last level is K = 2^(`BASE_LEVEL` + `ITERATIONS` - 1).
For example, 7 iterations give K = 2^4 to 2^10, the range of the stored SWME file. If you change the
starting level, three numbers have to agree, or the run and the plot will silently disagree about
which K each row is:

1. `initial_refinement_level` in the elixir (must equal `BASE_LEVEL`)
2. `BASE_LEVEL` and `ITERATIONS` in the matching `run_convergence_incremental_*_2d.jl`
3. `Base_level` in the matching `plot_convergence_*_2d.jl` (the level of the first row)

A driver resumes from the number of rows already in its CSV file, so to extend a finished run, raise
`ITERATIONS`. To start from scratch, delete or rename the CSV first. For a quick sanity check, use a
fresh CSV and `ITERATIONS = 4`, which gives K = 2^4 to 2^7 and finishes quickly.

**Cost warning.** The time step is fixed, so each level costs about four times the previous one. On
a single thread the linear model took about 15 minutes, 52 minutes, 3.6 hours and 13.8 hours for
K = 2^4, 2^5, 2^6 and 2^7. K = 2^10 per direction is roughly a million elements, far beyond the
1024 elements of the 1D case. Use the incremental drivers above and run them in `tmux` or `nohup`.

## Figures 7 & 8: lake-at-rest, x-only (Example 4, y-independent case)

```julia
julia> include("2Dcodes/figures/run_both_stone_throw_2d.jl")       # once
julia> include("2Dcodes/figures/plot_figure4_from_restart_2d.jl")  # anytime after
```

- Figure 7 is `Figure4_1D_slice.pdf`, the 1D paper style line plot along x.
- Figure 8 is `Figure5_2D.pdf`, the entropy and the lake-at-rest error over time.
- The same plot run also writes `Figure4_2D.pdf`, the 2D heatmaps, which is not used in the thesis.

WB writes to `out_wb/` and NWB to `out_nwb/`. Both use the nonlinear model (N = 2), P = 1, K = 64,
g = 9.812, H0 = 1.75, the periodic domain [-4,4]^2 and final time t = 8000, with the perturbation
in x only. WB uses the entropy variable Lax-Friedrichs dissipation and NWB the plain local
Lax-Friedrichs dissipation. The two runs are long, so use `tmux` or `nohup`.

## Figures 9 & 10: lake-at-rest, radial (Example 4, two-dimensional case)

```julia
julia> include("2Dcodes/figures/run_both_stone_throw_radial_2d.jl")       # once
julia> include("2Dcodes/figures/plot_figure4_radial_from_restart_2d.jl")  # anytime after
```

- Figure 9 is `Figure4_radial_2D.pdf`. It shows H, u_m, v_m and alpha_1 at the final time, WB next
  to NWB, as 2D heatmaps.
- Figure 10 is `Figure5_radial_2D.pdf`, the entropy and the lake-at-rest error over time.

WB writes to `out_wb_radial/` and NWB to `out_nwb_radial/`. The parameters are the same as for
Figures 7 & 8, but with a radial perturbation, a radially symmetric bathymetry and the isotropic
shock capturing indicator, so the second direction and the alpha-beta coupling are genuinely
exercised. There is no 1D slice figure for this test, since the solution varies in y.

## Figures 11, 12 & 13: circular dam break (Example 5)

Circular dam break with h = 2 inside the unit disk and h = 1 outside, both initially at rest, flat
bottom, periodic domain [-4,4]^2. N = 2, P = 3, K = 64, g = 9.812, final time t = 1.5, shock
capturing with the isotropic indicator. The solution is saved every dt = 0.02. There are two
variants, which differ only in the initial moments.

**Zero initial moments (Figure 11)**

```julia
julia> include("2Dcodes/figures/run_dam_break_2d.jl")                    # once
julia> include("2Dcodes/figures/plot_dam_break_from_solution_2d.jl")     # anytime after
```

Produces `Figure_dam_break_2D.pdf`. Writes to `out_dam_break/`.

**Nonzero initial moments (Figures 12 & 13)**

The second moments are set to a uniform alpha_2 = beta_2 = -0.25 at t = 0.

```julia
julia> include("2Dcodes/figures/run_dam_break_moments_2d.jl")                        # once
julia> include("2Dcodes/figures/plot_dam_break_moments_from_solution_2d.jl")         # Figure 12
julia> include("2Dcodes/figures/plot_dam_break_moments_indicator_2d.jl")             # Figure 13
```

- Figure 12 is `Figure_dam_break_moments_2D.pdf`.
- Figure 13 is `Figure_dam_break_moments_indicator_2D.pdf`. It shows alpha_2 (top row) next to the
  shock capturing indicator's blending value per element (bottom row). It reads the indicator from
  the same `solution_*.h5` files, so no new run is needed.

The run writes to `out_dam_break_moments/`. Figures 11 and 12 show H, u_m, v_m and alpha_2 (rows)
at four times (columns), taken as the first, roughly one third, roughly two thirds and last saved
file, with one colour scale shared along each row. The heatmaps are rasterized to keep the PDF
files small.

## Figures 14 - 17: hydrostatic Euler comparison (Example 6)

Comparison with exact stationary solutions of the hydrostatic Euler system from Boulanger,
Bristeau and Sainte-Marie (2013). The exact velocity profile is projected onto the moment basis to
build the initial condition, so the errors at t = 0 are not zero. The plotted surface velocity is
u_m + sum_i (-1)^i alpha_i, and analogously for v. Both solutions are smooth, so no shock capturing
is used. Both tests use K = 16, P = 3, final time t = 5, periodic boundaries, and save the solution
every dt = 0.1. The two figures of each variant are written by one plot script.

**y-independent case (Figures 14 & 15)**, Proposition 3.1 of the paper

```julia
julia> include("2Dcodes/figures/run_hydrostatic_euler_2d.jl")                  # once
julia> include("2Dcodes/figures/plot_hydrostatic_euler_comparison_2d.jl")      # anytime after
```

N = 4, g = 9.812, domain [0,1]^2, alpha = 0.05, beta = 1 and H0(x) = 1 + 0.1 sin(2 pi x). Writes to
`out_hydrostatic_euler/`.

- Figure 14 is `Figure_hydrostatic_euler_comparison_2D.pdf`, H and the surface velocity against x at
  four times, with the exact solution as a dashed line.
- Figure 15 is `Figure_hydrostatic_euler_error_2D.pdf`, the maximum error over time.

**Two-dimensional case (Figures 16 & 17)**, Section 4 of the paper with the parameters of its
Section 5.4

```julia
julia> include("2Dcodes/figures/run_hydrostatic_euler_xy_2d.jl")                   # once
julia> include("2Dcodes/figures/plot_hydrostatic_euler_xy_comparison_2d.jl")       # anytime after
```

N = 2, g = 9.812, alpha1 = 1, alpha2 = 2, beta = 1 and H0(xi) = 1 + 0.3 sin(xi) with
xi = alpha1 x + alpha2 y. The domain is [0, 2 pi]^2, a square as the tree mesh requires, which also
keeps H0 exactly periodic across both boundaries. Writes to `out_hydrostatic_euler_xy/`.

- Figure 16 is `Figure_hydrostatic_euler_xy_comparison_2D.pdf`, heatmaps of H, u_surface and
  v_surface at four times.
- Figure 17 is `Figure_hydrostatic_euler_xy_error_2D.pdf`, the maximum error over time.

---

## Visualizing results in ParaView

Any run's `solution_*.h5` files (from `SaveSolutionCallback`, **not** the `restart_*.h5` files,
which serve a different purpose) can be converted to VTK format and opened in ParaView for
interactive exploration and animation, using
[Trixi2Vtk.jl](https://github.com/trixi-framework/Trixi2Vtk.jl):

```julia
julia> import Pkg; Pkg.add("Trixi2Vtk")
julia> using Trixi2Vtk
julia> trixi2vtk("out_wb/solution_*.h5", output_directory = "out_wb_vtk")
julia> trixi2vtk("out_nwb/solution_*.h5", output_directory = "out_nwb_vtk")
```

Convert one run's folder at a time, and remove stale files from earlier runs at a different
resolution first, otherwise the conversion fails on a mesh mismatch. The dam break, radial smooth
wave and hydrostatic Euler runs save many closely spaced snapshots, so an animation is often more
informative than the static figures for those.

## Authors
- [Rima Said]() (RWTH Aachen University, Germany)
- [Robin Paar](https://www.acom.rwth-aachen.de/the-lab/team-people/name:robin_paar) (RWTH Aachen University, Germany)

## Disclaimer

Everything is provided as is and without warranty. Use at your own risk!
