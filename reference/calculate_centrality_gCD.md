# Calculate Generalized Cook's Distance for Centrality Measures

Computes generalized Cook's distance (gCD) for centrality measures
(Strength, Closeness, Betweenness) based on bootstrap covariance
matrices. For each case, the centrality vector from the full sample is
compared to the centrality vector obtained after removing that case.

## Usage

``` r
calculate_centrality_gCD(
  data,
  boot_result,
  case_ids = NULL,
  metric = c("Strength", "Closeness", "Betweenness"),
  sort = c("none", "increasing", "decreasing"),
  nCores = 1,
  ...
)
```

## Arguments

- data:

  Original data frame used in the bootstrap analysis. The first
  argument, so that it can be passed positionally, matching the
  convention of
  [`bootnet::estimateNetwork()`](https://rdrr.io/pkg/bootnet/man/estimateNetwork.html).

- boot_result:

  An object of class `"bootnetWithIndices"` returned by
  [`bootnet_with_indices()`](https://yangborui859-maker.github.io/netinf/reference/bootnet_with_indices.md).
  Provides the full sample network (`sample$graph`) and the bootstrap
  networks (`boots`) used to estimate the covariance matrix of the
  centrality measures.

- case_ids:

  Numeric vector of case IDs (row indices) to evaluate. If `NULL`
  (default), all cases in `data` are evaluated.

- metric:

  Character vector of centrality measures to compute. Can be one or more
  of `"Strength"`, `"Closeness"`, `"Betweenness"`.

- sort:

  Character. How to sort the output data frame:

  `"none"`

  :   (default) Original case order within each metric.

  `"increasing"`

  :   Sort by gCD within each metric, ascending.

  `"decreasing"`

  :   Sort by gCD within each metric, descending.

- nCores:

  Integer. Number of CPU cores for parallel estimation of the
  leave-one-out networks. Default is `1` (sequential). Values greater
  than 1 use a SOCK cluster via
  [`parallel::makeCluster()`](https://rdrr.io/r/parallel/makeCluster.html)
  and
  [`pbapply::pblapply()`](https://peter.solymos.org/pbapply/reference/pbapply.html).

- ...:

  Additional arguments passed to
  [`bootnet::estimateNetwork()`](https://rdrr.io/pkg/bootnet/man/estimateNetwork.html).
  The `default` argument is required, e.g. `default = "EBICglasso"`.

## Value

A data frame with one row per case-metric combination and columns:

- `case_id`: the case identifier

- `metric`: the centrality measure

- `gCD`: the generalized Cook's distance

The list of raw difference vectors (full-sample centrality minus
leave-one-out centrality) is attached as the attribute `"diff_vectors"`,
which can be used by
[`gcds_plot()`](https://yangborui859-maker.github.io/netinf/reference/gcds_plot.md)
and
[`gcds_md_plot()`](https://yangborui859-maker.github.io/netinf/reference/gcds_md_plot.md)
for visualization.

## Details

For each centrality measure, the covariance matrix of node-level
centrality values is estimated from the bootstrap samples stored in
`boot_result$boots`. The gCD for case \\i\\ is computed as \$\$gCD_i =
(\theta - \theta\_{(-i)})' V^{-1} (\theta - \theta\_{(-i)})\$\$ where
\\\theta\\ is the vector of centrality values in the full sample,
\\\theta\_{(-i)}\\ is the vector after removing case \\i\\, and \\V\\ is
the bootstrap covariance matrix. If \\V\\ is singular, the Moore-Penrose
pseudo-inverse from
[`MASS::ginv()`](https://rdrr.io/pkg/MASS/man/ginv.html) will be used.

## See also

[`bootnet_with_indices()`](https://yangborui859-maker.github.io/netinf/reference/bootnet_with_indices.md),
[`bootnet::estimateNetwork()`](https://rdrr.io/pkg/bootnet/man/estimateNetwork.html)

## Examples

``` r
data("test_data", package = "netinf")

boot_res <- bootnet_with_indices(
  test_data,
  nBoots  = 100,        # for demonstration; use 5000+ in practice
  default = "EBICglasso"
)
#> Note: bootnet will store only the following statistics:  edge, strength, outStrength, inStrength
#> Estimating sample network...
#> Estimating Network. Using package::function:
#>   - qgraph::EBICglasso for EBIC model selection
#>     - using glasso::glasso
#> Bootstrapping...
#> 
  |                                                                            
  |                                                                      |   0%
  |                                                                            
  |=                                                                     |   1%
  |                                                                            
  |=                                                                     |   2%
  |                                                                            
  |==                                                                    |   3%
  |                                                                            
  |===                                                                   |   4%
  |                                                                            
  |====                                                                  |   5%
  |                                                                            
  |====                                                                  |   6%
  |                                                                            
  |=====                                                                 |   7%
  |                                                                            
  |======                                                                |   8%
  |                                                                            
  |======                                                                |   9%
  |                                                                            
  |=======                                                               |  10%
  |                                                                            
  |========                                                              |  11%
  |                                                                            
  |========                                                              |  12%
  |                                                                            
  |=========                                                             |  13%
  |                                                                            
  |==========                                                            |  14%
  |                                                                            
  |==========                                                            |  15%
  |                                                                            
  |===========                                                           |  16%
  |                                                                            
  |============                                                          |  17%
  |                                                                            
  |=============                                                         |  18%
  |                                                                            
  |=============                                                         |  19%
  |                                                                            
  |==============                                                        |  20%
  |                                                                            
  |===============                                                       |  21%
  |                                                                            
  |===============                                                       |  22%
  |                                                                            
  |================                                                      |  23%
  |                                                                            
  |=================                                                     |  24%
  |                                                                            
  |==================                                                    |  25%
  |                                                                            
  |==================                                                    |  26%
  |                                                                            
  |===================                                                   |  27%
  |                                                                            
  |====================                                                  |  28%
  |                                                                            
  |====================                                                  |  29%
  |                                                                            
  |=====================                                                 |  30%
  |                                                                            
  |======================                                                |  31%
  |                                                                            
  |======================                                                |  32%
  |                                                                            
  |=======================                                               |  33%
  |                                                                            
  |========================                                              |  34%
  |                                                                            
  |========================                                              |  35%
  |                                                                            
  |=========================                                             |  36%
  |                                                                            
  |==========================                                            |  37%
  |                                                                            
  |===========================                                           |  38%
  |                                                                            
  |===========================                                           |  39%
  |                                                                            
  |============================                                          |  40%
  |                                                                            
  |=============================                                         |  41%
  |                                                                            
  |=============================                                         |  42%
  |                                                                            
  |==============================                                        |  43%
  |                                                                            
  |===============================                                       |  44%
  |                                                                            
  |================================                                      |  45%
  |                                                                            
  |================================                                      |  46%
  |                                                                            
  |=================================                                     |  47%
  |                                                                            
  |==================================                                    |  48%
  |                                                                            
  |==================================                                    |  49%
  |                                                                            
  |===================================                                   |  50%
  |                                                                            
  |====================================                                  |  51%
  |                                                                            
  |====================================                                  |  52%
  |                                                                            
  |=====================================                                 |  53%
  |                                                                            
  |======================================                                |  54%
  |                                                                            
  |======================================                                |  55%
  |                                                                            
  |=======================================                               |  56%
  |                                                                            
  |========================================                              |  57%
  |                                                                            
  |=========================================                             |  58%
  |                                                                            
  |=========================================                             |  59%
  |                                                                            
  |==========================================                            |  60%
  |                                                                            
  |===========================================                           |  61%
  |                                                                            
  |===========================================                           |  62%
  |                                                                            
  |============================================                          |  63%
  |                                                                            
  |=============================================                         |  64%
  |                                                                            
  |==============================================                        |  65%
  |                                                                            
  |==============================================                        |  66%
  |                                                                            
  |===============================================                       |  67%
  |                                                                            
  |================================================                      |  68%
  |                                                                            
  |================================================                      |  69%
  |                                                                            
  |=================================================                     |  70%
  |                                                                            
  |==================================================                    |  71%
  |                                                                            
  |==================================================                    |  72%
  |                                                                            
  |===================================================                   |  73%
  |                                                                            
  |====================================================                  |  74%
  |                                                                            
  |====================================================                  |  75%
  |                                                                            
  |=====================================================                 |  76%
  |                                                                            
  |======================================================                |  77%
  |                                                                            
  |=======================================================               |  78%
  |                                                                            
  |=======================================================               |  79%
  |                                                                            
  |========================================================              |  80%
  |                                                                            
  |=========================================================             |  81%
  |                                                                            
  |=========================================================             |  82%
  |                                                                            
  |==========================================================            |  83%
  |                                                                            
  |===========================================================           |  84%
  |                                                                            
  |============================================================          |  85%
  |                                                                            
  |============================================================          |  86%
  |                                                                            
  |=============================================================         |  87%
  |                                                                            
  |==============================================================        |  88%
  |                                                                            
  |==============================================================        |  89%
  |                                                                            
  |===============================================================       |  90%
  |                                                                            
  |================================================================      |  91%
  |                                                                            
  |================================================================      |  92%
  |                                                                            
  |=================================================================     |  93%
  |                                                                            
  |==================================================================    |  94%
  |                                                                            
  |==================================================================    |  95%
  |                                                                            
  |===================================================================   |  96%
  |                                                                            
  |====================================================================  |  97%
  |                                                                            
  |===================================================================== |  98%
  |                                                                            
  |===================================================================== |  99%
  |                                                                            
  |======================================================================| 100%
#> Computing statistics...
#> 
  |                                                                            
  |                                                                      |   0%
  |                                                                            
  |=                                                                     |   1%
  |                                                                            
  |=                                                                     |   2%
  |                                                                            
  |==                                                                    |   3%
  |                                                                            
  |===                                                                   |   4%
  |                                                                            
  |====                                                                  |   5%
  |                                                                            
  |====                                                                  |   6%
  |                                                                            
  |=====                                                                 |   7%
  |                                                                            
  |======                                                                |   8%
  |                                                                            
  |======                                                                |   9%
  |                                                                            
  |=======                                                               |  10%
  |                                                                            
  |========                                                              |  11%
  |                                                                            
  |========                                                              |  12%
  |                                                                            
  |=========                                                             |  13%
  |                                                                            
  |==========                                                            |  14%
  |                                                                            
  |==========                                                            |  15%
  |                                                                            
  |===========                                                           |  16%
  |                                                                            
  |============                                                          |  17%
  |                                                                            
  |=============                                                         |  18%
  |                                                                            
  |=============                                                         |  19%
  |                                                                            
  |==============                                                        |  20%
  |                                                                            
  |===============                                                       |  21%
  |                                                                            
  |===============                                                       |  22%
  |                                                                            
  |================                                                      |  23%
  |                                                                            
  |=================                                                     |  24%
  |                                                                            
  |==================                                                    |  25%
  |                                                                            
  |==================                                                    |  26%
  |                                                                            
  |===================                                                   |  27%
  |                                                                            
  |====================                                                  |  28%
  |                                                                            
  |====================                                                  |  29%
  |                                                                            
  |=====================                                                 |  30%
  |                                                                            
  |======================                                                |  31%
  |                                                                            
  |======================                                                |  32%
  |                                                                            
  |=======================                                               |  33%
  |                                                                            
  |========================                                              |  34%
  |                                                                            
  |========================                                              |  35%
  |                                                                            
  |=========================                                             |  36%
  |                                                                            
  |==========================                                            |  37%
  |                                                                            
  |===========================                                           |  38%
  |                                                                            
  |===========================                                           |  39%
  |                                                                            
  |============================                                          |  40%
  |                                                                            
  |=============================                                         |  41%
  |                                                                            
  |=============================                                         |  42%
  |                                                                            
  |==============================                                        |  43%
  |                                                                            
  |===============================                                       |  44%
  |                                                                            
  |================================                                      |  45%
  |                                                                            
  |================================                                      |  46%
  |                                                                            
  |=================================                                     |  47%
  |                                                                            
  |==================================                                    |  48%
  |                                                                            
  |==================================                                    |  49%
  |                                                                            
  |===================================                                   |  50%
  |                                                                            
  |====================================                                  |  51%
  |                                                                            
  |====================================                                  |  52%
  |                                                                            
  |=====================================                                 |  53%
  |                                                                            
  |======================================                                |  54%
  |                                                                            
  |======================================                                |  55%
  |                                                                            
  |=======================================                               |  56%
  |                                                                            
  |========================================                              |  57%
  |                                                                            
  |=========================================                             |  58%
  |                                                                            
  |=========================================                             |  59%
  |                                                                            
  |==========================================                            |  60%
  |                                                                            
  |===========================================                           |  61%
  |                                                                            
  |===========================================                           |  62%
  |                                                                            
  |============================================                          |  63%
  |                                                                            
  |=============================================                         |  64%
  |                                                                            
  |==============================================                        |  65%
  |                                                                            
  |==============================================                        |  66%
  |                                                                            
  |===============================================                       |  67%
  |                                                                            
  |================================================                      |  68%
  |                                                                            
  |================================================                      |  69%
  |                                                                            
  |=================================================                     |  70%
  |                                                                            
  |==================================================                    |  71%
  |                                                                            
  |==================================================                    |  72%
  |                                                                            
  |===================================================                   |  73%
  |                                                                            
  |====================================================                  |  74%
  |                                                                            
  |====================================================                  |  75%
  |                                                                            
  |=====================================================                 |  76%
  |                                                                            
  |======================================================                |  77%
  |                                                                            
  |=======================================================               |  78%
  |                                                                            
  |=======================================================               |  79%
  |                                                                            
  |========================================================              |  80%
  |                                                                            
  |=========================================================             |  81%
  |                                                                            
  |=========================================================             |  82%
  |                                                                            
  |==========================================================            |  83%
  |                                                                            
  |===========================================================           |  84%
  |                                                                            
  |============================================================          |  85%
  |                                                                            
  |============================================================          |  86%
  |                                                                            
  |=============================================================         |  87%
  |                                                                            
  |==============================================================        |  88%
  |                                                                            
  |==============================================================        |  89%
  |                                                                            
  |===============================================================       |  90%
  |                                                                            
  |================================================================      |  91%
  |                                                                            
  |================================================================      |  92%
  |                                                                            
  |=================================================================     |  93%
  |                                                                            
  |==================================================================    |  94%
  |                                                                            
  |==================================================================    |  95%
  |                                                                            
  |===================================================================   |  96%
  |                                                                            
  |====================================================================  |  97%
  |                                                                            
  |===================================================================== |  98%
  |                                                                            
  |===================================================================== |  99%
  |                                                                            
  |======================================================================| 100%

# Sort by gCD within each metric (descending)
gcd_res <- calculate_centrality_gCD(
  data        = test_data,
  boot_result = boot_res,
  case_ids    = 1:5,
  metric = c("Strength", "Closeness", "Betweenness"),
  sort        = "decreasing",
  default     = "EBICglasso"
)
#> Estimating Network. Using package::function:
#>   - qgraph::EBICglasso for EBIC model selection
#>     - using glasso::glasso
#> Estimating Network. Using package::function:
#>   - qgraph::EBICglasso for EBIC model selection
#>     - using glasso::glasso
#> Estimating Network. Using package::function:
#>   - qgraph::EBICglasso for EBIC model selection
#>     - using glasso::glasso
#> Estimating Network. Using package::function:
#>   - qgraph::EBICglasso for EBIC model selection
#>     - using glasso::glasso
#> Estimating Network. Using package::function:
#>   - qgraph::EBICglasso for EBIC model selection
#>     - using glasso::glasso
#> Warning: A dense regularized network was selected (lambda < 0.1 * lambda.max). Recent work indicates a possible drop in specificity. Interpret the presence of the smallest edges with care. Setting threshold = TRUE will enforce higher specificity, at the cost of sensitivity.
gcd_res
#> 
#> === Centrality generalized Cook's Distance (gCD) ===
#> Summary Statistics of gCD by Metric:
#> 
#> Metric: Strength
#>    Min Median   Mean    Max 
#>  0.007  0.055  0.043  0.063 
#> 
#> Metric: Closeness
#>    Min Median   Mean    Max 
#>  0.042  0.181  0.177  0.303 
#> 
#> Metric: Betweenness
#>    Min Median   Mean    Max 
#>  0.000  0.000  0.559  2.511 
#> 
#> * Use `print(x, n = 5)` to view top cases per metric, or `print(x, detailed = TRUE)` to view all.
```
