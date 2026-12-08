#' Plot Case Influence for a Selected Edge
#'
#' Plots the signed edge-weight change for each evaluated deletion, using
#' original case IDs and colors for the types of change. The subtitle reports
#' the number of evaluated case deletions and the original sample size.
#'
#' @param edge_result An `"edgeInfluence"` object from
#'   [calculate_edge_influence()].
#' @param node1,node2 Names of the two distinct nodes, in either order.
#' @param largest_x Non-negative integer. Label up to this many cases with
#'   the largest nonzero absolute changes. Ties use ascending case IDs.
#'   Use `0` to omit labels. The default is `5`.
#'
#' @return A `ggplot` object.
#' @seealso [edge_inclusion_plot()]
#' @examples
#' data("test_data", package = "netinf")
#' loo <- leave_one_out_analysis(
#'   rep(0, nrow(test_data)), test_data,
#'   top_n = 3, default = "EBICglasso", verbose = FALSE
#' )
#' edges <- calculate_edge_influence(loo, require_complete = FALSE)
#' edge_influence_plot(edges, "x2", "x6")
#' @export
edge_influence_plot <- function(edge_result, node1, node2, largest_x = 5L) {
  if (!inherits(edge_result, "edgeInfluence")) {
    stop("Expected an 'edgeInfluence' object.", call. = FALSE)
  }
  valid_node <- function(node) {
    is.character(node) && length(node) == 1L && !is.na(node) && nzchar(node)
  }
  if (missing(node1) || missing(node2) || !valid_node(node1) ||
      !valid_node(node2) || node1 == node2) {
    stop("Supply two distinct node names.", call. = FALSE)
  }
  if (!is.numeric(largest_x) || length(largest_x) != 1L ||
      !is.finite(largest_x) || largest_x < 0 || largest_x != floor(largest_x)) {
    stop("'largest_x' must be a non-negative integer.", call. = FALSE)
  }

  details <- edge_result$details
  edge_match <- (details$node1 == node1 & details$node2 == node2) |
                (details$node1 == node2 & details$node2 == node1)
  details <- details[edge_match, , drop = FALSE]
  if (nrow(details) == 0L) {
    stop("Requested edge was not found.", call. = FALSE)
  }

  change_labels <- c(
    disappearance = "Disappearance", appearance = "Appearance",
    sign_reversal = "Sign reversal", weight_change = "Weight change",
    unchanged = "Unchanged"
  )
  plot <- ggplot2::ggplot(details, ggplot2::aes(
    x = .data$case_id, y = .data$weight_change
  )) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = "grey60") +
    ggplot2::geom_segment(
      ggplot2::aes(xend = .data$case_id, yend = .data$weight_change),
      y = 0, colour = "grey60"
    ) +
    ggplot2::geom_point(ggplot2::aes(colour = .data$change_type)) +
    ggplot2::scale_colour_manual(
      values = c(disappearance = "#A74F55", appearance = "#237A6E",
                 sign_reversal = "#804B9C", weight_change = "#286C9D",
                 unchanged = "#646C75"),
      breaks = names(change_labels), labels = change_labels
    ) +
    ggplot2::labs(
      title = paste("Case Influence for", details$node1[1L], "-", details$node2[1L]),
      subtitle = paste(edge_result$n_cases, "of", edge_result$n_total_cases,
                       "cases evaluated"),
      x = "Case ID", y = "Edge weight change (full - LOO)", colour = "Change type"
    ) +
    ggplot2::theme_bw()

  labels <- details[details$abs_change > 0, , drop = FALSE]
  if (largest_x > 0L && nrow(labels) > 0L) {
    label_order <- order(-labels$abs_change, labels$case_id)
    labels <- labels[utils::head(label_order, min(largest_x, nrow(labels))), , drop = FALSE]
    plot <- plot + ggrepel::geom_text_repel(
      ggplot2::aes(label = .data$case_id), data = labels, seed = 1L,
      max.overlaps = Inf
    )
  }
  plot
}
