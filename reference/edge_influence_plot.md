# Plot Case Influence for a Selected Edge

Plots the signed edge-weight change for each evaluated deletion, using
original case IDs and colors for the types of change. The subtitle
reports the number of evaluated case deletions and the original sample
size.

## Usage

``` r
edge_influence_plot(edge_result, node1, node2, largest_x = 5L)
```

## Arguments

- edge_result:

  An `"edgeInfluence"` object from
  [`calculate_edge_influence()`](https://yangborui859-maker.github.io/netinf/reference/calculate_edge_influence.md).

- node1, node2:

  Names of the two distinct nodes, in either order.

- largest_x:

  Non-negative integer. Label up to this many cases with the largest
  nonzero absolute changes. Ties use ascending case IDs. Use `0` to omit
  labels. The default is `5`.

## Value

A `ggplot` object.

## See also

[`edge_inclusion_plot()`](https://yangborui859-maker.github.io/netinf/reference/edge_inclusion_plot.md)

## Examples

``` r
data("test_data", package = "netinf")
loo <- leave_one_out_analysis(
  rep(0, nrow(test_data)), test_data,
  top_n = 3, default = "EBICglasso", verbose = FALSE
)
edges <- calculate_edge_influence(loo, require_complete = FALSE)
#> Warning: Incomplete LOO analysis. Only 3 of 100 cases were evaluated. Proportions describe evaluated cases only.
edge_influence_plot(edges, "x2", "x6")
```
