# netinf-detailedguide

## Getting started with netinf

`netinf` identifies **influential cases** in psychological network
analysis.

In network analysis, we often care about “which cases have the largest
impact on the results?” For example, after removing a case, does the
global strength, the centrality ranking, or even the sign of an edge
change? `netinf` strings these diagnostic steps together into a coherent
workflow.

This package contains the following three main parts:

1.  **Core components**: extracting case indices from bootstrap samples
    → computing empirical influence values → leave-one-out validation →
    computing centrality gCD
2.  **All-in-one function**:
    [`influence_diagnostic()`](https://yangborui859-maker.github.io/netinf/reference/influence_diagnostic.md)
    performs all of the above in one call
3.  **Visualization**: plots for case, edge, and centrality diagnostics

### Table of contents

- [Overview](#overview)
- [Step 1: bootnet_with_indices](#step-1)
- [Step 2: calculate_empirical_influence](#step-2)
- [Step 3: leave_one_out_analysis](#step-3)
  - [Summarize influence by edge](#summarize-influence-by-edge)
- [Step 4: calculate_centrality_gCD](#step-4)
- [All-in-one: influence_diagnostic](#all-in-one)
- [Visualization](#visualization)
  - [influence_plot](#plot-influence)
  - [gcds_plot](#plot-gcds)
  - [gcds_md_plot](#plot-gcds-md)

------------------------------------------------------------------------

## Overview

`netinf` is designed as a **bottom-up pipeline**:

| Step | Function | Purpose |
|----|----|----|
| 1 | [`bootnet_with_indices()`](https://yangborui859-maker.github.io/netinf/reference/bootnet_with_indices.md) | Extract case indices from bootstrap samples |
| 2 | [`calculate_empirical_influence()`](https://yangborui859-maker.github.io/netinf/reference/calculate_empirical_influence.md) | Compute empirical influence value per case |
| 3 | [`leave_one_out_analysis()`](https://yangborui859-maker.github.io/netinf/reference/leave_one_out_analysis.md) | Validate candidates via leave-one-out |
| 4 | [`calculate_centrality_gCD()`](https://yangborui859-maker.github.io/netinf/reference/calculate_centrality_gCD.md) | Diagnose centrality changes via generalized Cook’s distance |

We can run each step manually, or use
[`influence_diagnostic()`](https://yangborui859-maker.github.io/netinf/reference/influence_diagnostic.md)
to run all four steps in one call.

## Step 1: bootnet_with_indices

## The core idea: why we need case indices

### What bootstrap does in network analysis

The core of network analysis is estimating a network structure (e.g., a
partial correlation network, a GLASSO network). But **how stable is the
estimated network?**

The standard approach is **bootstrap**: draw $`n`$ cases with
replacement from the original data and re-estimate the network.
Repeating this $`B`$ times gives us $`B`$ “resampled networks”, which we
can use to assess the confidence intervals of edge weights, the
stability of centrality, and so on.

Mathematically, the $`b`$-th bootstrap sample is:

``` math
X^{(b)} = \{x_{i_1^{(b)}}, x_{i_2^{(b)}}, \dots, x_{i_n^{(b)}}\}
```

where each $`i_k^{(b)} \in \{1, 2, \dots, n\}`$ is a **case index drawn
with replacement** from the original data.

### The problem: `bootnet` does not store these indices by default

By default,
[`bootnet::bootnet()`](https://rdrr.io/pkg/bootnet/man/bootnet.html)
uses `memorysaver = TRUE`. To save memory, it does **not** store the
bootstrap data, nor the sampling indices $`i_k^{(b)}`$.

But to compute the “empirical influence” of each case—which measures how
much a case influences the results via its inclusion frequency—we **must
know which cases were drawn in each bootstrap sample**.

### The solution: `bootnet_with_indices()`

[`bootnet_with_indices()`](https://yangborui859-maker.github.io/netinf/reference/bootnet_with_indices.md)
does three things:

1.  Calls
    [`bootnet::bootnet()`](https://rdrr.io/pkg/bootnet/man/bootnet.html)
    with `memorysaver = FALSE`, so that the data from each bootstrap
    sample is retained
2.  Recovers the original case indices from the **row names** of each
    bootstrap dataset
3.  By default, uses `keep_data = FALSE` to discard the data immediately
    after the indices are extracted, saving memory

The returned object is a `bootnetWithIndices` object: a `bootnet` result
with an additional object `bootIndices`.

## Basic usage

### Setup

``` r

library(netinf)
```

We use a simulated dataset based on the 9 variables from the
HolzingerSwineford1939 dataset in lavaan.

``` r

set.seed(123)
dat <- lavaan::HolzingerSwineford1939
datused <- dat[, paste0("x", 1:9)]

sample_idx <- sample(1:nrow(datused), 99)
data_99 <- datused[sample_idx, ]
means_99 <- colMeans(data_99)
sds_99 <- sapply(data_99, sd)
case_100 <- numeric(9)

#One influential case
names(case_100) <- paste0("x", 1:9)
case_100 <- means_99 + 2 * sds_99
data <- rbind(data_99, case_100)
rownames(data) <- seq_len(nrow(data))
```

### Calling `bootnet_with_indices()`

``` r

set.seed(1)
boot_res <- bootnet_with_indices(
  data,
  nBoots = 5000,
  default = "EBICglasso",
  verbose = FALSE
)
```

### Structure of the returned object

``` r

class(boot_res)
#> [1] "bootnetWithIndices" "bootnet"
names(boot_res)
#> [1] "sampleTable" "bootTable"   "sample"      "boots"       "type"        "sampleSize"  "bootIndices"
```

In addition to the `bootnet` objects (`sample`, `boots`, `sampleTable`,
`bootTable`, etc.), there is one extra object “bootIndices”:

``` r

# The case indices drawn in each bootstrap sample
length(boot_res$bootIndices)      # equals nBoots
#> [1] 5000
str(boot_res$bootIndices[[1]])    # indices from the first bootstrap
#>  num [1:100] 68 39 1 34 87 43 14 82 59 51 ...
```

`bootIndices[[b]]` is a vector of length $`n`$. Its $`k`$-th element
indicates which row of the original data was drawn at position $`k`$ in
the $`b`$-th bootstrap sample.

These indices are the input to
[`calculate_empirical_influence()`](https://yangborui859-maker.github.io/netinf/reference/calculate_empirical_influence.md),
which turns them into a numeric influence value per case.

## Step 2: calculate_empirical_influence

### Why this step exists

This step use very little computing power to output some valuable
information in addition to the work that researchers inevitably have to
do. And this is why we do not conduct leave-one-out analysis directly.

We need a **single number per case** that quantifies: *how much does
this case influence the network’s global structure?*

[`calculate_empirical_influence()`](https://yangborui859-maker.github.io/netinf/reference/calculate_empirical_influence.md)
answers this question by regressing a network-level summary (global
strength) on the inclusion counts of each case.

#### Global strength

For each bootstrap network, compute its **global strength(sum of
absolute edge weights)**:

``` math
\text{GS}^{(b)} = \sum_{j < k} |w_{jk}^{(b)}|
```

where $`w_{jk}^{(b)}`$ is the edge weight between nodes $`j`$ and $`k`$
in the $`b`$-th bootstrap network.

#### Inclusion counts

For each case $`i`$ and bootstrap sample $`b`$, let:

``` math
c_i^{(b)} = \text{number of times case } i \text{ appears in bootstrap sample } b
```

This is exactly the information stored in `bootIndices[[b]]` (as a
frequency table).

#### The regression

We fit a linear model:

``` math
\text{GS}^{(b)} = \beta_0 + \sum_{i=1}^{n} \beta_i \cdot c_i^{(b)} + \varepsilon^{(b)}
```

The coefficient of empirical influence $`\beta_i`$ measures **how much
case $`i`$ contributes to global strength**.

#### Two details

1.  **Drop one case to avoid collinearity.** Since
    $`\sum_i c_i^{(b)} = n`$ for every $`b`$, the inclusion counts are
    perfectly collinear with the intercept. The function drops case 1
    and sets its influence value via the sum-to-zero constraint.

2.  **Center to mean zero.** After estimating
    $`\beta_1, \dots, \beta_n`$, the values are centered:
    ``` math
    \tilde{\beta}_i = \beta_i - \frac{1}{n} \sum_{j=1}^{n} \beta_j
    ```
    so that the average influence is 0. Positive values mean “including
    this case increases global strength”; negative values mean the
    opposite.

### Basic usage

``` r

empic <- calculate_empirical_influence(boot_res)
```

The result is a numeric vector of length $`n`$, with a class
`"empiricalInfluence"`:

``` r

class(empic)
#> [1] "empiricalInfluence"
length(empic)
#> [1] 100
```

### Structure of the output

``` r

print(empic, n = 10)    #For demo, only 10 cases were printed(10 cases with largest abs value)
#>
#> === Empirical Influence ===
#>  Case_ID Influence
#>      100    10.554
#>       73     9.838
#>       23     8.167
#>       14    -7.784
#>       24     5.525
#>       82     5.506
#>       18    -4.969
#>       52     4.471
#>       78     4.404
#>       70    -4.092
summary(as.numeric(empic))
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max.
#> -7.7837 -1.6230 -0.4559  0.0000  1.1463 10.5542
```

### Interpreting the output

A **large positive** value for case $`i`$ means:

> Including case $`i`$ in the sample tends to **increase** global
> strength.

A **large negative** value means:

> Including case $`i`$ tends to **decrease** global strength.

> **Note**: These values are **regression coefficients**. In this
> regression, each case’s **inclusion proportion** in a bootstrap sample
> ranges from 0 (never drawn) to 1 (always drawn). The coefficient for
> case $`i`$ therefore quantifies: *how much the predicted global
> strength changes when case $`i`$’s inclusion proportion moves from 0
> to 1, holding the other cases constant in the regression sense*.
>
> This is a **hypothetical 0-to-1 change**—in any single bootstrap
> sample the proportions sum to 1, so no case can independently reach 1.
> The values are meaningful only for **ranking cases within the same
> analysis**. To measure the actual change in global strength, use
> [`leave_one_out_analysis()`](https://yangborui859-maker.github.io/netinf/reference/leave_one_out_analysis.md)
> (see [Step 3](#step-3)), which physically removes the case and
> re-estimates the network. \## Possible pitfalls

#### 1. `nBoots` must be large enough

If `nBoots` is too small, the regression may not stable. Roughly
speaking, 5000+ is good.

#### 2. Sparse network need more boots

If all bootstrap networks have almost the same global strength (e.g.,
because the network is nearly empty), the response variable has almost
zero variance and the regression may fails when `nBoots` is small.

### Next step

The empirical influence values identify **candidate** influential
cases—those with large absolute coefficient. The next function,
[`leave_one_out_analysis()`](https://yangborui859-maker.github.io/netinf/reference/leave_one_out_analysis.md),
**validates** these candidates by actually removing them from the data
and re-estimating the network, one case at a time (or several at once if
specifying `remove_cases`).

## Step 3: leave_one_out_analysis

### Why this step exists

To confirm that a candidate truly matters, we need to **actually remove
it** from the data, **re-estimate the network**, and see what changes.
This is what
[`leave_one_out_analysis()`](https://yangborui859-maker.github.io/netinf/reference/leave_one_out_analysis.md)
does.

### The idea

#### Leave-one/multiple-out validation

The core operation is simple: take the data, **remove one or several
cases**, re-estimate the network, and compare it to the full-sample
network.

For a single case $`i`$:

``` math
\hat{G}^{(-i)} = \text{estimateNetwork}(X \setminus \{x_i\})
```

For a set of cases $`S`$:

``` math
\hat{G}^{(-S)} = \text{estimateNetwork}(X \setminus \{x_{i} : i \in S\})
```

The function supports both:

- **Single-case removal**: remove one case at a time and compare each
  result to the full network. This is the classic leave-one-out (LOO)
  design and returns an object of class `looAnalysis`.
- **Multi-case removal**: remove several cases **simultaneously** and
  compare the resulting network to the full network. This is a
  leave-multiple-out (LMO) design and returns an object of class
  `looMultiAnalysis`.

The multi-case design is also useful when you suspect that several cases
act **jointly**—their combined effect may differ from the sum of
individual effects, especially if they are correlated or share a common
pattern.

For each removed case or set, the re-estimated network
$`\hat{G}^{(-i)}`$ (or $`\hat{G}^{(-S)}`$) is compared to the
full-sample network $`\hat{G}`$ on several dimensions:

- **Global strength**: how much does the sum of absolute edge weights
  change?
- **Disappearance** occurs when a nonzero weight becomes zero.
- **Appearance** occurs when a zero weight becomes nonzero.
- **Sign reversal** occurs when a positive weight becomes negative or a
  negative weight becomes positive.

#### Three selection methods

Choose cases with `remove_cases`, `threshold`, or `top_n`. Leave all
three arguments unset with the default `direction = "both"` to evaluate
every case individually. The table shows how the selection arguments
work with that default.

| Method | Argument | Behavior |
|----|----|----|
| Manual | `remove_cases` | vector of case IDs |
| Threshold | `threshold` | Select cases with $`|\text{empirical influence}| > \theta`$ |
| Top-N | `top_n` | Select the $`N`$ cases with largest $`|\text{empirical influence}|`$ |

If more than one is supplied, the priority is **`remove_cases` \>
`threshold` \> `top_n`**, and a warning tells you which arguments are
ignored.

#### Direction

The `direction` argument filters cases using their empirical influence
scores from Step 2. It applies to `threshold`, `top_n`, and the default
selection used when all three case selection arguments are unset.

- `"both"` uses absolute scores.
- `"positive"` selects cases with positive scores.
- `"negative"` selects cases with negative scores.

#### Two output classes

- **Separate single-case deletions** return `looAnalysis`. This includes
  one manually selected case, any number of cases selected by
  `threshold` or `top_n`, and the default run over all cases.
- **One simultaneous deletion** of multiple cases with `remove_cases`
  returns `looMultiAnalysis`.

### Basic usage

#### Option 1: select the top 3 most influential cases

``` r

loo_res <- leave_one_out_analysis(
  influence_result = empic,
  data             = data,
  top_n            = 3,
  default          = "EBICglasso",
  verbose          = FALSE
)
```

#### Option 2: select by threshold

``` r

loo_thr <- leave_one_out_analysis(
  influence_result = empic,
  data             = data,
  threshold        = 0.02,
  direction        = "both",
  default          = "EBICglasso",
  verbose          = FALSE
)
```

#### Option 3: manually remove specific cases(if multiple cases are specified, only leave-multiple-out now)

``` r

lmo_res <- leave_one_out_analysis(
  influence_result = empic,
  data             = data,
  remove_cases     = c(3, 7, 12),
  default          = "EBICglasso",
  verbose          = FALSE
)
```

### Structure of the output

#### For `looAnalysis` (one case at a time)

``` r

print(loo_res, detailed = TRUE)  # Set detailed = TRUE to print all results
#> Leave-One-Out Analysis Results
#> ==============================
#> Selection method: top_3
#> Number of cases analyzed: 3
#>
#> Summary of Structural Changes:
#>  Total_Edges_Changed Number_of_Cases
#>                    6               1
#>                    1               1
#>                    0               1
#>
#> Top 3 cases ranked by Total Structural Changes:
#>  case_id empirical_influence global_weight-strength_change global_weight-strength_change(%) n_edges_disappeared n_edges_appeared
#>      100           10.554229                  0.7557114974                      20.91975478                   6                0
#>       73            9.837622                  0.0973086900                       2.69371836                   1                0
#>       23            8.166919                  0.0009796011                       0.02711751                   0                0
#>  n_edges_reversed
#>                 0
#>                 0
#>                 0
#>
#>
#> === Without Case 100: Structure Changes ===
#>
#> Edges disappeared:
#>   x2 -- x6 : 0.038092121741292263 -> 0
#>   x2 -- x7 : -0.070443780586514806 -> 0
#>   x4 -- x7 : 0.025130867389584893 -> 0
#>   x6 -- x7 : 0.027369962399648878 -> 0
#>   x3 -- x8 : 0.040670512932712358 -> 0
#>   x7 -- x9 : 0.032621213662403996 -> 0
#>
#> Edges appeared:
#>   None
#>
#> Edge sign reversals:
#>   None
#>
#>
#> === Without Case 73: Structure Changes ===
#>
#> Edges disappeared:
#>   x1 -- x8 : 0.014833658354640828 -> 0
#>
#> Edges appeared:
#>   None
#>
#> Edge sign reversals:
#>   None
#>
#>
#> === Without Case 23: Structure Changes ===
#>
#> Edges disappeared:
#>   None
#>
#> Edges appeared:
#>   None
#>
#> Edge sign reversals:
#>   None
```

#### For `looMultiAnalysis` (multiple cases at once)

``` r

print(lmo_res, detailed = TRUE)
#> Leave-Multiple-Out Analysis Results
#> ===================================
#>
#> Removed cases: 3, 7, 12
#> Number of removed cases: 3
#>
#> Summary:
#>   case_ids global_weight-strength_change global_weight-strength_change(%)
#> 1 3, 7, 12                   -0.05325883                        -1.474322
#>
#> === Without Cases 3, 7, 12: Structure Changes ===
#>
#> Edges disappeared:
#>   None
#>
#> Edges appeared:
#>   None
#>
#> Edge sign reversals:
#>   None
```

Columns:

- `case_id`: the case removed
- `empirical_influence`: value from Step 2
- `global_weight_strength_change`: how much global strength changed
- `global_weight_strength_change_pct`: change as a percentage
- `n_edges_disappeared`, `n_edges_appeared`, `n_edges_reversed`: counts
  of structural changes

### Summarize influence by edge

[`calculate_edge_influence()`](https://yangborui859-maker.github.io/netinf/reference/calculate_edge_influence.md)
reuses the fitted networks from a `looAnalysis` object. It includes all
$`p(p-1)/2`$ possible undirected edges among $`p`$ nodes, including
edges whose estimated weights are zero in every fit. The `summary` table
has one row per edge. The `details` table has one row per edge and
evaluated deletion, with the original case ID, both weights, and their
signed difference (full-sample weight minus case-deleted weight).

`inclusion_prop` is the fraction of evaluated LOO fits with a nonzero
weight. `positive_prop`, `negative_prop`, and `zero_prop` are the
fractions with a weight greater than, less than, or exactly equal to
zero. These proportions use the unrounded edge weights. The positive and
negative proportions add up to inclusion, and all three sign proportions
add up to one. The summary also counts disappearances, appearances, and
sign reversals relative to the full-sample weight.

Complete LOO fits a network after removing each original case
individually. Selected-case LOO runs separate deletions for a subset of
cases. `n_cases` gives the number of evaluated deletions,
`n_total_cases` gives the original sample size, and `complete_loo`
indicates full coverage. The denominator for the proportions is
`n_cases` in both designs. In complete LOO it equals `n_total_cases`.
The proportions describe sensitivity to deletion in the observed sample.

In this example, we perform separate single-case deletions for all
cases.

The resulting LOO networks are passed to
[`calculate_edge_influence()`](https://yangborui859-maker.github.io/netinf/reference/calculate_edge_influence.md).

``` r

edge_inf <- calculate_edge_influence(loo_all)

edge_inf[c("n_cases", "n_total_cases", "complete_loo")]
#> $n_cases
#> [1] 100
#>
#> $n_total_cases
#> [1] 100
#>
#> $complete_loo
#> [1] TRUE

head(edge_inf$summary)
#>   node1 node2 full_weight inclusion_prop positive_prop negative_prop zero_prop mean_loo_weight sd_loo_weight min_loo_weight
#> 1    x1    x2   0.1009283              1             1             0         0       0.1005324   0.009827643     0.06323096
#> 2    x1    x3   0.3130854              1             1             0         0       0.3119608   0.009063805     0.26073503
#> 3    x2    x3   0.1510411              1             1             0         0       0.1497677   0.011981002     0.08821898
#> 4    x1    x4   0.1550615              1             1             0         0       0.1545819   0.009165411     0.11989945
#> 5    x2    x4   0.0000000              0             0             0         1       0.0000000   0.000000000     0.00000000
#> 6    x3    x4   0.0000000              0             0             0         1       0.0000000   0.000000000     0.00000000
#>   max_loo_weight max_abs_change most_influential_case n_max_ties n_disappeared n_appeared n_reversed
#> 1      0.1412527     0.04032434                    81          1             0          0          0
#> 2      0.3377283     0.05235038                   100          1             0          0          0
#> 3      0.1800275     0.06282212                   100          1             0          0          0
#> 4      0.1952236     0.04016209                    29          1             0          0          0
#> 5      0.0000000     0.00000000                    NA          0             0          0          0
#> 6      0.0000000     0.00000000                    NA          0             0          0          0
```

Researchers can also examine a specific edge of substantive interest.
For example, consider the edge between `x2` and `x6`.

``` r

edge_summary <- subset(
  edge_inf$summary,
  node1 == "x2" & node2 == "x6"
)

edge_details <- subset(
  edge_inf$details,
  node1 == "x2" & node2 == "x6"
)

edge_summary
#>    node1 node2 full_weight inclusion_prop positive_prop negative_prop zero_prop mean_loo_weight sd_loo_weight min_loo_weight
#> 12    x2    x6  0.03809212           0.97          0.97             0      0.03      0.03724718   0.009665505              0
#>    max_loo_weight max_abs_change most_influential_case n_max_ties n_disappeared n_appeared n_reversed
#> 12     0.06388358     0.03809212                    48          3             3          0          0

subset(
  edge_details,
  change_type == "disappearance",
  select = case_id
)
#>      case_id
#> 12       100
#> 1812      61
#> 3576      48
```

For the `x2`–`x6` edge, the summary identifies the case with the largest
absolute change and the details list cases whose deletion makes the edge
disappear. These questions can yield different case IDs. For example,
with a full-sample weight of 0.20, a deletion that produces zero makes
the edge disappear with an absolute change of 0.20. A deletion that
produces −0.10 reverses the sign with an absolute change of 0.30.

#### Visualizing edge-level influence

The following plots display the sign proportions across edges and the
signed weight changes for a selected edge, respectively.

``` r

edge_inclusion_plot(edge_inf)
```

![Proportions of positive, negative, and zero weights for each edge
across leave-one-out networks](figure/edge-inclusion-plot-1.png)

plot of chunk edge-inclusion-plot

``` r

edge_influence_plot(edge_inf, "x2", "x6")
```

![Changes in the x2-x6 edge weight after individual case deletions,
colored by change type](figure/edge-specific-influence-plot-1.png)

plot of chunk edge-specific-influence-plot

#### Selected-case LOO

Alternatively, researchers may focus on a subset of candidate
influential cases. For example, the three selected deletions in
`loo_res` can be reused by setting `require_complete = FALSE`.

``` r

edge_selected <- calculate_edge_influence(
  loo_res,
  require_complete = FALSE
)
```

In this case, the function issues a warning about incomplete coverage,
and all proportions are calculated using only the evaluated cases.

### Possible pitfalls

#### 1. `threshold` must be non-negative

If you want cases with influence **below** a cutoff (e.g.,
$`\beta_i < -0.5`$), use `direction = "negative"` and a **positive**
threshold:

``` r

# A correct demo: threshold is positive, direction controls the tail
leave_one_out_analysis(empic, data,
                       threshold = 0.5,
                       direction = "negative")
```

#### 2. Multiple-case removal is not simply “the sum of individual effects”

When `remove_cases` has length \> 1, the function removes all cases
**simultaneously**. This is different from removing them one at a
time—the joint effect may differ from individual effects combined,
especially if the cases are correlated.

## Step 4: calculate_centrality_gCD

### Why this step exists

[`leave_one_out_analysis()`](https://yangborui859-maker.github.io/netinf/reference/leave_one_out_analysis.md)
gave a comprehensive description of how a influential cases works in a
network analysis, and the following function
[`calculate_centrality_gCD()`](https://yangborui859-maker.github.io/netinf/reference/calculate_centrality_gCD.md)will
uses a generalized Cook’s distance(gCD) to summarize the overall change
in the **centrality vector**, providing a single, easy-to-interpret
index to guide users’ decision.

### The idea

#### The centrality vector(only support ‘Strength’, ‘Closeness’, and ‘Betweenness’ now)

For a given centrality measure (Strength, Closeness, or Betweenness),
let

``` math
\theta = (\theta_1, \theta_2, \dots, \theta_p)
```

be the vector of centrality values across the $`p`$ nodes, computed from
the full-sample network. Similarly, let

``` math
\theta^{(-i)} = (\theta_1^{(-i)}, \theta_2^{(-i)}, \dots, \theta_p^{(-i)})
```

be the centrality vector after removing case $`i`$.

#### The difference vector

Define the difference:

``` math
d_i = \theta - \theta^{(-i)}
```

#### The covariance matrix $`V`$

From the bootstrap networks (`boot_result$boots`), compute the
centrality vector for each sample:

``` math
\theta^{(1)}, \theta^{(2)}, \dots, \theta^{(B)}
```

Then estimate their covariance:

``` math
V = \mathrm{Cov}(\theta^{(1)}, \dots, \theta^{(B)}) \in \mathbb{R}^{p \times p}
```

#### The generalized Cook’s distance

The gCD for case $`i`$ is the **squared Mahalanobis distance** of
$`d_i`$:

``` math
\text{gCD}_i = d_i^\top V^{-1} d_i
```

#### Handling singular $`V`$

If $`V`$ is singular, `V^{-1}` does not exist. The function detects this
and falls back to the **Moore-Penrose pseudo-inverse**
([`MASS::ginv`](https://rdrr.io/pkg/MASS/man/ginv.html)), issuing a
warning:

    Warning: Covariance matrix for Strength is singular;
    Moore-Penrose pseudo-inverse was used.

### Basic usage

``` r

gcd_res <- calculate_centrality_gCD(
  data        = data,
  boot_result = boot_res,
  case_ids    = c(100, 75, 50, 25),
  metric      = c("Strength", "Closeness", "Betweenness"),
  default     = "EBICglasso",
  verbose     = FALSE
)
```

### Structure of the output

The result is a **data frame** with one row per case × metric:

``` r

gcd_res
#>
#> === Centrality generalized Cook's Distance (gCD) ===
#> Summary Statistics of gCD by Metric:
#>
#> Metric: Strength
#>    Min Median   Mean    Max
#>  0.092  0.106  0.743  2.670
#>
#> Metric: Closeness
#>    Min Median   Mean    Max
#>  0.063  0.130  0.633  2.210
#>
#> Metric: Betweenness
#>    Min Median   Mean    Max
#>  0.838  1.355  1.643  3.024
#>
#> * Use `print(x, n = 5)` to view top cases per metric, or `print(x, detailed = TRUE)` to view all.
print(gcd_res, detailed = TRUE)
#>
#> === Centrality generalized Cook's Distance (gCD) ===
#>  case_id      metric        gCD
#>      100 Betweenness 3.02445721
#>       25 Betweenness 1.87117778
#>       75 Betweenness 0.83791464
#>       50 Betweenness 0.83791464
#>      100   Closeness 2.20986968
#>       75   Closeness 0.15354288
#>       25   Closeness 0.10603953
#>       50   Closeness 0.06266901
#>      100    Strength 2.66955723
#>       75    Strength 0.10710609
#>       50    Strength 0.10466219
#>       25    Strength 0.09214964
```

Columns:

- `case_id`: the case
- `metric`: `"Strength"`, `"Closeness"`, or `"Betweenness"`
- `gCD`: the generalized Cook’s distance

### Interpreting the output

A **large gCD** means the case substantially shifts the centrality
vector. The value has no upper bound, so interpretation is
**relative**—compare cases within the same dataset and metric.

### Possible pitfalls

#### 1. Singular covariance matrix

If some nodes are constant across all bootstrap networks (e.g., isolated
nodes), $`V`$ is singular. The function warns and falls back to the
pseudo-inverse. **This is not an error**, but a sign that the centrality
estimates for those nodes are not meaningful.

#### 2. Small `nBoots` produces unstable $`V`$

The covariance matrix $`V`$ is estimated from `nBoots` samples. With
small `nBoots`, gCD values become unreliable. As recommended before,
5000+ is good.

### Next step

The next section shows how to run all four steps in **one call** with
[`influence_diagnostic()`](https://yangborui859-maker.github.io/netinf/reference/influence_diagnostic.md).:

1.  [`bootnet_with_indices()`](https://yangborui859-maker.github.io/netinf/reference/bootnet_with_indices.md)
    — bootstrap with case indices
2.  [`calculate_empirical_influence()`](https://yangborui859-maker.github.io/netinf/reference/calculate_empirical_influence.md)
    — per-case influence values
3.  [`leave_one_out_analysis()`](https://yangborui859-maker.github.io/netinf/reference/leave_one_out_analysis.md)
    — validate candidates
4.  [`calculate_centrality_gCD()`](https://yangborui859-maker.github.io/netinf/reference/calculate_centrality_gCD.md)
    — centrality-level diagnosis

## All-in-one: influence_diagnostic

[`influence_diagnostic()`](https://yangborui859-maker.github.io/netinf/reference/influence_diagnostic.md)
wraps **all four steps** into a single call. Step 1
([`bootnet_with_indices()`](https://yangborui859-maker.github.io/netinf/reference/bootnet_with_indices.md))
is **optional** and depends on the input: if you pass raw data, the
function runs four steps for you; if you pass an `bootnetWithIndices`
object, the function skips the first step and reuses your existing
bootstrap result. Which input to use depends on your workflow.

``` r

diag <- influence_diagnostic(
  data               = data,
  nBoots             = 5000,
  top_n              = 3,
  centrality_metrics = "Strength",
  default            = "EBICglasso",
  verbose            = FALSE
)
```

## Visualization

The three plotting functions accept either the output of
\[[`influence_diagnostic()`](https://yangborui859-maker.github.io/netinf/reference/influence_diagnostic.md)\]\[influence_diagnostic\]
(all-in-one) or the output of the individual step functions
(\[[`calculate_empirical_influence()`](https://yangborui859-maker.github.io/netinf/reference/calculate_empirical_influence.md)\]\[calculate_empirical_influence\]
and
\[[`calculate_centrality_gCD()`](https://yangborui859-maker.github.io/netinf/reference/calculate_centrality_gCD.md)\]\[calculate_centrality_gCD\]).

### influence_plot

[`influence_plot()`](https://yangborui859-maker.github.io/netinf/reference/influence_plot.md)
shows the empirical influence value of each case.

**Accepted inputs:**

- An `influenceDiagnostic` object (from \[influence_diagnostic()\])
- An `empiricalInfluence` vector (from
  \[calculate_empirical_influence()\])
- A named numeric vector, matrix, or data frame

**Example** using the all-in-one object:

``` r

influence_plot(diag, largest_x = 3)
```

![Empirical influence across cases, with the three largest absolute
values labeled](figure/influence-from-diagnostic-plot-1.png)

plot of chunk influence-from-diagnostic-plot

**Or** using the output of
[`calculate_empirical_influence()`](https://yangborui859-maker.github.io/netinf/reference/calculate_empirical_influence.md)
directly:

``` r

influence_plot(empic, largest_x = 3)
```

![Empirical influence across cases, with the three largest absolute
values labeled](figure/influence-plot-1.png)

plot of chunk influence-plot

### loo_plot

[`loo_plot()`](https://yangborui859-maker.github.io/netinf/reference/plot.looAnalysis.md)
(or [`plot()`](https://rdrr.io/r/graphics/plot.default.html) applied to
a `looAnalysis` object) generates a side-by-side network comparison
before and after removing an influential case. Blue edges mark
disappearances, appearances, and sign reversals. Line width reflects the
absolute edge weight.

**Accepted inputs:**

- A `looAnalysis` or `looMultiAnalysis` object (from
  \[leave_one_out_analysis()\])

**Example** plotting the top 1 influential case of the input by default:

``` r

loo_plot(loo_res, n = 1)
```

![Full-sample and case-deleted networks with changes in edge structure
highlighted](figure/loo-plot-1.png)

plot of chunk loo-plot

### gcds_plot

[`gcds_plot()`](https://yangborui859-maker.github.io/netinf/reference/gcds_plot.md)
shows gCD on the x-axis and centrality change on the y-axis, with a
separate panel per centrality measure.

**Accepted inputs:** - An `influenceDiagnostic` object (from
\[influence_diagnostic()\]) - A data frame returned by
\[calculate_centrality_gCD()\] (with a `"diff_vectors"` attribute)

**Example** using the all-in-one object:

``` r

gcds_plot(diag, metrics = "Strength")
```

![Mean absolute strength change versus generalized Cook's distance for
cases selected by the
diagnostic](figure/gcds-strength-from-diagnostic-plot-1.png)

plot of chunk gcds-strength-from-diagnostic-plot

**Or** using the output of
[`calculate_centrality_gCD()`](https://yangborui859-maker.github.io/netinf/reference/calculate_centrality_gCD.md)
directly:

``` r

gcds_plot(gcd_res, metrics = "Strength")
```

![Mean absolute strength change versus generalized Cook's distance for
cases 100, 75, 50, and 25](figure/gcds-strength-plot-1.png)

plot of chunk gcds-strength-plot

### gcds_md_plot

[`gcds_md_plot()`](https://yangborui859-maker.github.io/netinf/reference/gcds_md_plot.md)
adds Mahalanobis distance to the picture: cases are plotted by
Mahalanobis distance (x) and mean absolute centrality change (y), with
bubble size representing gCD.

**Accepted inputs:**

- An `influenceDiagnostic` object (from \[influence_diagnostic()\])
- A data frame returned by \[calculate_centrality_gCD()\] (with a
  `"diff_vectors"` attribute)
- Plus the original `data` argument

**Example** using the all-in-one object:

``` r

gcds_md_plot(diag, data = data, metric = "Strength")
```

![Mean absolute strength change versus Mahalanobis distance for cases
selected by the diagnostic, with point size showing generalized Cook's
distance](figure/gcds-md-strength-from-diagnostic-plot-1.png)

plot of chunk gcds-md-strength-from-diagnostic-plot

**Or** using the output of Step 4 directly:

``` r

gcds_md_plot(gcd_res, data = data, metric = "Strength")
```

![Mean absolute strength change versus Mahalanobis distance for cases
100, 75, 50, and 25, with point size showing generalized Cook's
distance](figure/gcds-md-strength-plot-1.png)

plot of chunk gcds-md-strength-plot
