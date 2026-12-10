#' Edge-Level Case Influence Analysis
#'
#' Summarizes how individual edges respond to case deletion using fitted
#' leave-one-out (LOO) networks.
#'
#' @param loo_result A `"looAnalysis"` object from [leave_one_out_analysis()]
#'   or an `"influenceDiagnostic"` object from [influence_diagnostic()] with
#'   single-case LOO results.
#' @param require_complete Logical. Require every original case to have been
#'   individually removed (`TRUE`, the default). With `FALSE`, incomplete
#'   coverage produces a warning and proportions use the evaluated cases.
#' @param n_total_cases Original sample size. Supply this for older results
#'   that lack sample-size metadata and are supplied without a diagnostic
#'   object containing the original data.
#'
#' @details
#' The analysis covers every possible undirected edge, including edges absent
#' from the full-sample network. Inclusion is the proportion of evaluated LOO
#' networks with nonzero weight. Positive, negative, and zero proportions
#' describe the sign of the unrounded LOO weights. Signed change is the full
#' weight minus the LOO weight. Disappearance, appearance, and sign reversal
#' are classified relative to the full-sample weight.
#'
#' For each edge, the case with maximum absolute change is identified by its
#' original row index. For exact nonzero ties, the summary gives the smallest
#' case ID and counts all tied cases. If every change is zero, the case ID is
#' `NA` and the tie count is zero. The sample standard deviation of the LOO
#' weights describes their dispersion and is `NA` for one evaluated case.
#'
#' The statistics describe sensitivity to deletion in the observed sample.
#' They do not estimate the probability that an edge exists in the population.
#' The analysis reuses the fitted networks without estimating new ones.
#'
#' @return A list of class `"edgeInfluence"` containing:
#'   \describe{
#'     \item{`summary`}{One row per possible edge with its full-sample weight,
#'       inclusion and sign proportions, mean, standard deviation, minimum,
#'       and maximum LOO weights, maximum absolute change, associated case ID,
#'       tie count, and counts of disappearance, appearance, and sign reversal.}
#'     \item{`details`}{One row per edge and evaluated case with the full and
#'       LOO weights, signed and absolute changes, and `change_type`:
#'       `disappearance`, `appearance`, `sign_reversal`, `weight_change`, or
#'       `unchanged`.}
#'     \item{`case_ids`}{Original row indices of evaluated cases, in fit order.}
#'     \item{`n_cases`}{Number of evaluated cases.}
#'     \item{`n_total_cases`}{Original sample size.}
#'     \item{`complete_loo`}{Whether all original cases were evaluated.}
#'   }
#' @seealso [leave_one_out_analysis()], [influence_diagnostic()],
#'   [edge_inclusion_plot()], [edge_influence_plot()]
#' @examples
#' data("test_data", package = "netinf")
#' boot_res <- bootnet_with_indices(
#'   test_data,
#'   nBoots  = 100,        # for demonstration; use 5000+ in practice
#'   default = "EBICglasso"
#' )
#' empic <- calculate_empirical_influence(boot_res)
#'
#' loo_res <- leave_one_out_analysis(
#'   empic, test_data,
#'   top_n   = 3,
#'   default = "EBICglasso",
#'   verbose = FALSE
#' )
#'
#' edges <- calculate_edge_influence(loo_res, require_complete = FALSE) # Only 3 LOO results included for demonstration.
#' @export
calculate_edge_influence <- function(loo_result,
                                     require_complete = TRUE,
                                     n_total_cases = NULL) {
  wrapper_n <- NULL
  if (inherits(loo_result, "influenceDiagnostic")) {
    wrapper_n <- nrow(loo_result$data)
    loo_result <- loo_result$loo_validation
  }
  if (inherits(loo_result, "looMultiAnalysis") ||
      !inherits(loo_result, "looAnalysis")) {
    stop("'loo_result' must contain single-case LOO networks.", call. = FALSE)
  }
  if (!is.logical(require_complete) || length(require_complete) != 1L ||
      is.na(require_complete)) {
    stop("'require_complete' must be TRUE or FALSE.", call. = FALSE)
  }

  case_ids <- loo_result$case_ids
  if (!is.numeric(case_ids) || !is.null(dim(case_ids)) || !length(case_ids) ||
      any(!is.finite(case_ids)) || any(case_ids < 1) ||
      any(case_ids != floor(case_ids)) || anyDuplicated(case_ids)) {
    stop("Invalid case IDs in 'loo_result'.", call. = FALSE)
  }
  n_cases <- length(case_ids)
  reduced_networks <- loo_result$reduced_networks
  if (!is.list(reduced_networks) || length(reduced_networks) != n_cases) {
    stop("Case IDs and reduced networks do not match.", call. = FALSE)
  }

  valid_size <- function(size) {
    is.numeric(size) && length(size) == 1L && is.finite(size) &&
      size == floor(size) && size >= max(case_ids)
  }
  stored_n <- loo_result$n_total_cases
  if (is.null(stored_n)) stored_n <- wrapper_n
  if (!is.null(stored_n) && !valid_size(stored_n)) {
    stop("Invalid total sample size in 'loo_result'.", call. = FALSE)
  }
  if (is.null(n_total_cases)) n_total_cases <- stored_n
  if (is.null(n_total_cases)) {
    stop("Total sample size is unavailable. Supply 'n_total_cases'.", call. = FALSE)
  }
  if (!valid_size(n_total_cases)) {
    stop("Invalid total sample size or case IDs.", call. = FALSE)
  }
  if (!is.null(stored_n) && n_total_cases != stored_n) {
    stop("'n_total_cases' conflicts with the LOO object.", call. = FALSE)
  }
  # Unique positive IDs bounded by the sample size guarantee full coverage.
  complete_loo <- n_cases == n_total_cases
  if (!complete_loo) {
    coverage <- paste0("Only ", n_cases, " of ", n_total_cases,
                       " cases were evaluated.")
    if (require_complete) {
      stop("Complete LOO analysis is required. ", coverage, call. = FALSE)
    }
    warning("Incomplete LOO analysis. ", coverage,
            " Proportions describe evaluated cases only.", call. = FALSE)
  }

  network_graph <- function(network) {
    if (!is.list(network)) {
      stop("Invalid network weight matrix.", call. = FALSE)
    }
    graph <- network$graph
    if (!is.matrix(graph) || !is.numeric(graph) ||
        nrow(graph) != ncol(graph) || any(!is.finite(graph))) {
      stop("Invalid network weight matrix.", call. = FALSE)
    }
    if (isTRUE(network$directed) || any(abs(graph - t(graph)) > 1e-10)) {
      stop("Only undirected networks are supported.", call. = FALSE)
    }
    graph
  }
  full_network <- loo_result$full_network
  full_graph <- network_graph(full_network)
  n_nodes <- ncol(full_graph)
  if (n_nodes < 2L) {
    stop("The network must contain at least two nodes.", call. = FALSE)
  }

  node_names <- colnames(full_graph)
  if (is.null(node_names)) node_names <- rownames(full_graph)
  if (is.null(node_names)) node_names <- full_network$labels
  if (is.null(node_names)) node_names <- loo_result$node_names
  if (is.null(node_names)) node_names <- paste0("Node", seq_len(n_nodes))
  node_names <- as.character(node_names)
  if (length(node_names) != n_nodes || anyNA(node_names) ||
      any(!nzchar(node_names)) || anyDuplicated(node_names)) {
    stop("Invalid node names.", call. = FALSE)
  }
  check_node_order <- function(graph, labels) {
    names_to_check <- dimnames(graph)
    if (is.null(rownames(graph)) && is.null(colnames(graph))) {
      names_to_check <- list(labels)
    }
    for (names_in_graph in names_to_check) {
      if (!is.null(names_in_graph) &&
          !identical(as.character(names_in_graph), node_names)) {
        stop("Node order differs across networks.", call. = FALSE)
      }
    }
  }
  check_node_order(full_graph, full_network$labels)

  upper <- upper.tri(full_graph)
  edges <- which(upper, arr.ind = TRUE)
  n_edges <- nrow(edges)
  node1 <- node_names[edges[, 1L]]
  node2 <- node_names[edges[, 2L]]
  full_weights <- full_graph[upper]

  # Graphs are stored in the same order as case_ids.
  loo_weights <- vapply(reduced_networks, function(network) {
    graph <- network_graph(network)
    if (!identical(dim(graph), dim(full_graph))) {
      stop("LOO and full-network dimensions differ.", call. = FALSE)
    }
    check_node_order(graph, network$labels)
    graph[upper]
  }, FUN.VALUE = numeric(n_edges))
  # vapply returns a vector when there is only one edge.
  dim(loo_weights) <- c(n_edges, n_cases)

  # Each column uses the same full-sample reference for its edges.
  weight_changes <- full_weights - loo_weights
  abs_changes <- abs(weight_changes)
  max_abs_change <- apply(abs_changes, 1L, max)
  most_influential_case <- rep(NA_integer_, n_edges)
  n_max_ties <- integer(n_edges)
  for (edge in which(max_abs_change > 0)) {
    tied_cases <- case_ids[abs_changes[edge, ] == max_abs_change[edge]]
    most_influential_case[edge] <- min(tied_cases)
    n_max_ties[edge] <- length(tied_cases)
  }

  disappeared <- (full_weights != 0) & (loo_weights == 0)
  appeared <- (full_weights == 0) & (loo_weights != 0)
  reversed <- ((full_weights > 0) & (loo_weights < 0)) |
              ((full_weights < 0) & (loo_weights > 0))
  change_type <- rep("unchanged", length(weight_changes))
  change_type[weight_changes != 0] <- "weight_change"
  change_type[disappeared] <- "disappearance"
  change_type[appeared] <- "appearance"
  change_type[reversed] <- "sign_reversal"

  summary <- data.frame(
    node1 = node1,
    node2 = node2,
    full_weight = full_weights,
    inclusion_prop = rowMeans(loo_weights != 0),
    positive_prop = rowMeans(loo_weights > 0),
    negative_prop = rowMeans(loo_weights < 0),
    zero_prop = rowMeans(loo_weights == 0),
    mean_loo_weight = rowMeans(loo_weights),
    sd_loo_weight = apply(loo_weights, 1L, stats::sd),
    min_loo_weight = apply(loo_weights, 1L, min),
    max_loo_weight = apply(loo_weights, 1L, max),
    max_abs_change = max_abs_change,
    most_influential_case = most_influential_case,
    n_max_ties = n_max_ties,
    n_disappeared = rowSums(disappeared),
    n_appeared = rowSums(appeared),
    n_reversed = rowSums(reversed),
    stringsAsFactors = FALSE
  )
  details <- data.frame(
    case_id = rep(case_ids, each = n_edges),
    node1 = rep(node1, times = n_cases),
    node2 = rep(node2, times = n_cases),
    full_weight = rep(full_weights, times = n_cases),
    loo_weight = as.vector(loo_weights),
    weight_change = as.vector(weight_changes),
    abs_change = as.vector(abs_changes),
    change_type = change_type,
    stringsAsFactors = FALSE
  )
  structure(list(summary = summary, details = details, case_ids = case_ids,
                 n_cases = n_cases, n_total_cases = n_total_cases,
                 complete_loo = complete_loo),
            class = c("edgeInfluence", "list"))
}
