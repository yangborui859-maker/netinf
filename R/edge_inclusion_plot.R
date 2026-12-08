#' Plot Edge Sign Proportions Across LOO Networks
#'
#' Displays the proportions of positive, negative, and zero weights for each
#' edge. The subtitle reports the number of evaluated case deletions and the
#' original sample size.
#'
#' @param edge_result An `"edgeInfluence"` object from
#'   [calculate_edge_influence()].
#' @param show_never_present Logical. Show edges with zero weight in the
#'   full-sample network and every evaluated LOO network. The default is
#'   `FALSE`.
#'
#' @return A `ggplot` object.
#' @seealso [edge_influence_plot()]
#' @examples
#' data("test_data", package = "netinf")
#' loo <- leave_one_out_analysis(
#'   rep(0, nrow(test_data)), test_data,
#'   top_n = 3, default = "EBICglasso", verbose = FALSE
#' )
#' edges <- calculate_edge_influence(loo, require_complete = FALSE)
#' edge_inclusion_plot(edges)
#' @export
edge_inclusion_plot <- function(edge_result, show_never_present = FALSE) {
  if (!inherits(edge_result, "edgeInfluence")) {
    stop("Expected an 'edgeInfluence' object.", call. = FALSE)
  }
  if (!is.logical(show_never_present) || length(show_never_present) != 1L ||
      is.na(show_never_present)) {
    stop("'show_never_present' must be TRUE or FALSE.", call. = FALSE)
  }

  summary <- edge_result$summary
  if (!show_never_present) {
    present <- summary$full_weight != 0 | summary$inclusion_prop > 0
    summary <- summary[present, , drop = FALSE]
  }
  if (nrow(summary) == 0L) {
    stop("No edges to display. Set 'show_never_present = TRUE'.", call. = FALSE)
  }

  edge_order <- order(summary$inclusion_prop, summary$node1, summary$node2)
  summary <- summary[edge_order, , drop = FALSE]
  edge_labels <- make.unique(paste(summary$node1, summary$node2, sep = " - "))
  sign_labels <- c("Positive", "Negative", "Zero")
  plot_data <- data.frame(
    edge = factor(rep(edge_labels, 3L), levels = edge_labels),
    sign = factor(rep(sign_labels, each = nrow(summary)), levels = sign_labels),
    proportion = c(summary$positive_prop, summary$negative_prop, summary$zero_prop)
  )

  ggplot2::ggplot(plot_data, ggplot2::aes(
    x = .data$edge, y = .data$proportion, fill = .data$sign
  )) +
    ggplot2::geom_col(position = ggplot2::position_stack(reverse = TRUE)) +
    ggplot2::coord_flip() +
    ggplot2::scale_y_continuous(
      breaks = seq(0, 1, by = 0.25),
      labels = function(value) paste0(round(100 * value), "%")
    ) +
    ggplot2::scale_fill_manual(values = c(
      Positive = "#237A6E", Negative = "#A74F55", Zero = "#B8BDC5"
    )) +
    ggplot2::labs(
      title = "Edge Sign Proportions",
      subtitle = paste(edge_result$n_cases, "of", edge_result$n_total_cases,
                       "cases evaluated"),
      x = "Edge", y = "LOO proportion", fill = "Edge sign"
    ) +
    ggplot2::theme_bw()
}
