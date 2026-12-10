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
