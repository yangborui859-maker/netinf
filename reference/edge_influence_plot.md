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
