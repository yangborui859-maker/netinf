# Edge-Level Case Influence Analysis

Summarizes how individual edges respond to case deletion using fitted
leave-one-out (LOO) networks.

## Usage

``` r
calculate_edge_influence(
  loo_result,
  require_complete = TRUE,
  n_total_cases = NULL
)
```

## Arguments

- loo_result:

  A `"looAnalysis"` object from
  [`leave_one_out_analysis()`](https://yangborui859-maker.github.io/netinf/reference/leave_one_out_analysis.md)
  or an `"influenceDiagnostic"` object from
  [`influence_diagnostic()`](https://yangborui859-maker.github.io/netinf/reference/influence_diagnostic.md)
  with single-case LOO results.

- require_complete:

  Logical. Require every original case to have been individually removed
  (`TRUE`, the default). With `FALSE`, incomplete coverage produces a
  warning and proportions use the evaluated cases.

- n_total_cases:

  Original sample size. Supply this for older results that lack
  sample-size metadata and are supplied without a diagnostic object
  containing the original data.

## Value

A list of class `"edgeInfluence"` containing:

- `summary`:

  One row per possible edge with its full-sample weight, inclusion and
  sign proportions, mean, standard deviation, minimum, and maximum LOO
  weights, maximum absolute change, associated case ID, tie count, and
  counts of disappearance, appearance, and sign reversal.

- `details`:

  One row per edge and evaluated case with the full and LOO weights,
  signed and absolute changes, and `change_type`: `disappearance`,
  `appearance`, `sign_reversal`, `weight_change`, or `unchanged`.

- `case_ids`:

  Original row indices of evaluated cases, in fit order.

- `n_cases`:

  Number of evaluated cases.

- `n_total_cases`:

  Original sample size.

- `complete_loo`:

  Whether all original cases were evaluated.

## Details

The analysis covers every possible undirected edge, including edges
absent from the full-sample network. Inclusion is the proportion of
evaluated LOO networks with nonzero weight. Positive, negative, and zero
proportions describe the sign of the unrounded LOO weights. Signed
change is the full weight minus the LOO weight. Disappearance,
appearance, and sign reversal are classified relative to the full-sample
weight.

For each edge, the case with maximum absolute change is identified by
its original row index. For exact nonzero ties, the summary gives the
smallest case ID and counts all tied cases. If every change is zero, the
case ID is `NA` and the tie count is zero. The sample standard deviation
of the LOO weights describes their dispersion and is `NA` for one
evaluated case.

The statistics describe sensitivity to deletion in the observed sample.
They do not estimate the probability that an edge exists in the
population. The analysis reuses the fitted networks without estimating
new ones.

## See also

[`leave_one_out_analysis()`](https://yangborui859-maker.github.io/netinf/reference/leave_one_out_analysis.md),
[`influence_diagnostic()`](https://yangborui859-maker.github.io/netinf/reference/influence_diagnostic.md),
[`edge_inclusion_plot()`](https://yangborui859-maker.github.io/netinf/reference/edge_inclusion_plot.md),
[`edge_influence_plot()`](https://yangborui859-maker.github.io/netinf/reference/edge_influence_plot.md)

## Examples

``` r
data("test_data", package = "netinf")
# Illustrate selected-case LOO with a neutral screening vector.
loo <- leave_one_out_analysis(
  rep(0, nrow(test_data)), test_data,
  top_n = 3, default = "EBICglasso", verbose = FALSE
)
edges <- calculate_edge_influence(loo, require_complete = FALSE)
#> Warning: Incomplete LOO analysis. Only 3 of 100 cases were evaluated. Proportions describe evaluated cases only.
head(edges$summary)
#>   node1 node2 full_weight inclusion_prop positive_prop negative_prop zero_prop
#> 1    x1    x2   0.1009283              1             1             0         0
#> 2    x1    x3   0.3130854              1             1             0         0
#> 3    x2    x3   0.1510411              1             1             0         0
#> 4    x1    x4   0.1550615              1             1             0         0
#> 5    x2    x4   0.0000000              0             0             0         1
#> 6    x3    x4   0.0000000              0             0             0         1
#>   mean_loo_weight sd_loo_weight min_loo_weight max_loo_weight max_abs_change
#> 1      0.09986731   0.005435544     0.09410281      0.1048997    0.006825508
#> 2      0.31121721   0.006127614     0.30448506      0.3164691    0.008600351
#> 3      0.14896680   0.002321249     0.14654532      0.1511728    0.004495781
#> 4      0.14343327   0.012328664     0.13537461      0.1576257    0.019686860
#> 5      0.00000000   0.000000000     0.00000000      0.0000000    0.000000000
#> 6      0.00000000   0.000000000     0.00000000      0.0000000    0.000000000
#>   most_influential_case n_max_ties n_disappeared n_appeared n_reversed
#> 1                     3          1             0          0          0
#> 2                     3          1             0          0          0
#> 3                     2          1             0          0          0
#> 4                     2          1             0          0          0
#> 5                    NA          0             0          0          0
#> 6                    NA          0             0          0          0
```
