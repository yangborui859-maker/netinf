# Plot Edge Sign Proportions Across LOO Networks

Displays the proportions of positive, negative, and zero weights for
each edge. The subtitle reports the number of evaluated case deletions
and the original sample size.

## Usage

``` r
edge_inclusion_plot(edge_result, show_never_present = FALSE)
```

## Arguments

- edge_result:

  An `"edgeInfluence"` object from
  [`calculate_edge_influence()`](https://yangborui859-maker.github.io/netinf/reference/calculate_edge_influence.md).

- show_never_present:

  Logical. Show edges with zero weight in the full-sample network and
  every evaluated LOO network. The default is `FALSE`.

## Value

A `ggplot` object.

## See also

[`edge_influence_plot()`](https://yangborui859-maker.github.io/netinf/reference/edge_influence_plot.md)

## Examples

``` r
data("test_data", package = "netinf")
loo <- leave_one_out_analysis(
  rep(0, nrow(test_data)), test_data,
  top_n = 3, default = "EBICglasso", verbose = FALSE
)
edges <- calculate_edge_influence(loo, require_complete = FALSE)
#> Warning: Incomplete LOO analysis. Only 3 of 100 cases were evaluated. Proportions describe evaluated cases only.
edge_inclusion_plot(edges)
```
