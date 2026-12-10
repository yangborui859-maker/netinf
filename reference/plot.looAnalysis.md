# Plot Method for looAnalysis and looMultiAnalysis Objects

Visualizes the structural changes in a network before and after removing
an influential case. Disappeared, appeared, and sign-reversed edges are
highlighted in blue. By default, edge widths reflect absolute edge
weights on a shared scale within each pair of panels.

## Usage

``` r
# S3 method for class 'looAnalysis'
plot(x, n = 1, qgraph_args = list(), ...)

loo_plot(x, n = 1, qgraph_args = list(), ...)

# S3 method for class 'looMultiAnalysis'
plot(x, n = 1, qgraph_args = list(), ...)
```

## Arguments

- x:

  An object of class `"looAnalysis"` or `"looMultiAnalysis"`.

- n:

  Integer. Number of top influential cases to plot side-by-side. Default
  is 1.

- qgraph_args:

  Additional arguments passed to
  [`qgraph::qgraph()`](https://rdrr.io/pkg/qgraph/man/qgraph.html).
  `edge.width`, if supplied, must be a finite, non-negative numeric
  scalar. A positive `maximum` can extend the shared scale beyond the
  largest absolute edge weight in the pair.

- ...:

  Additional arguments (currently unused).

## Value

Invisibly returns `NULL`.
