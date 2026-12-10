edge_test_graph <- function(ab, ac, bc) {
  nodes <- c("A", "B", "C")
  matrix(c(0, ab, ac, ab, 0, bc, ac, bc, 0), 3L, byrow = TRUE,
         dimnames = list(nodes, nodes))
}

edge_test_loo <- function() {
  structure(list(
    full_network = list(graph = edge_test_graph(.30, 0, -.20)),
    reduced_networks = list(
      list(graph = edge_test_graph(0, .10, -.15)),
      list(graph = edge_test_graph(-.04, 0, -.20)),
      list(graph = edge_test_graph(.30, 0, .20))
    ),
    case_ids = c(3L, 1L, 2L),
    n_cases = 3L,
    n_total_cases = 3L
  ), class = c("looAnalysis", "list"))
}

test_that("edge summaries use full-sample weights and every evaluated fit", {
  out <- calculate_edge_influence(edge_test_loo())
  expect_s3_class(out, "edgeInfluence")
  expect_true(out$complete_loo)
  expect_identical(out$case_ids, c(3L, 1L, 2L))
  expect_equal(nrow(out$summary), 3L)
  expect_equal(nrow(out$details), 9L)

  s <- out$summary
  ab <- s[s$node1 == "A" & s$node2 == "B", ]
  expect_equal(ab$full_weight, .30)
  expect_equal(ab$inclusion_prop, 2 / 3)
  expect_equal(ab$positive_prop, 1 / 3)
  expect_equal(ab$negative_prop, 1 / 3)
  expect_equal(ab$zero_prop, 1 / 3)
  expect_equal(ab$mean_loo_weight, mean(c(0, -.04, .30)))
  expect_equal(ab$sd_loo_weight, stats::sd(c(0, -.04, .30)))
  expect_equal(ab$min_loo_weight, -.04)
  expect_equal(ab$max_loo_weight, .30)
  expect_equal(ab$max_abs_change, .34)
  expect_equal(ab$most_influential_case, 1L)
  expect_equal(ab$n_disappeared, 1L)
  expect_equal(ab$n_appeared, 0L)
  expect_equal(ab$n_reversed, 1L)
  expect_equal(s$positive_prop + s$negative_prop + s$zero_prop, rep(1, 3))
  expect_equal(s$positive_prop + s$negative_prop, s$inclusion_prop)

  ac <- s[s$node1 == "A" & s$node2 == "C", ]
  expect_equal(ac$full_weight, 0)
  expect_equal(ac$inclusion_prop, 1 / 3)
  expect_equal(ac$n_appeared, 1L)
  expect_equal(ac$most_influential_case, 3L)

  bc <- s[s$node1 == "B" & s$node2 == "C", ]
  expect_equal(bc$full_weight, -.20)
  expect_equal(bc$inclusion_prop, 1)
  expect_equal(bc$n_reversed, 1L)
  expect_equal(bc$max_abs_change, .40)
  expect_equal(bc$most_influential_case, 2L)
})

test_that("edge details preserve case order, direction, and structural categories", {
  d <- calculate_edge_influence(edge_test_loo())$details
  ab <- d[d$node1 == "A" & d$node2 == "B", ]
  expect_identical(ab$case_id, c(3L, 1L, 2L))
  expect_equal(ab$loo_weight, c(0, -.04, .30))
  expect_equal(ab$weight_change, c(.30, .34, 0))
  expect_equal(ab$change_type, c("disappearance", "sign_reversal", "unchanged"))

  ac <- d[d$node1 == "A" & d$node2 == "C" & d$case_id == 3L, ]
  expect_equal(ac$weight_change, -.10)
  expect_equal(ac$change_type, "appearance")

  bc <- d[d$node1 == "B" & d$node2 == "C", ]
  expect_equal(bc$weight_change, c(-.05, 0, -.40))
  expect_equal(bc$abs_change, c(.05, 0, .40))
  expect_equal(bc$change_type, c("weight_change", "unchanged", "sign_reversal"))
})

test_that("coverage is explicit and proportions use the evaluated cases", {
  loo <- edge_test_loo()
  loo$n_total_cases <- 10L
  expect_error(calculate_edge_influence(loo), "Complete LOO")
  expect_warning(out <- calculate_edge_influence(loo, require_complete = FALSE),
                 "3 of 10")
  expect_false(out$complete_loo)
  expect_equal(out$n_cases, 3L)
  expect_equal(out$n_total_cases, 10L)
  expect_equal(out$summary$inclusion_prop[1L], 2 / 3)
})

test_that("unchanged edges have no maximum-change case", {
  loo <- edge_test_loo()
  loo$reduced_networks <- rep(list(loo$full_network), 3L)
  out <- calculate_edge_influence(loo)
  expect_equal(out$summary$max_abs_change, rep(0, 3))
  expect_true(all(is.na(out$summary$most_influential_case)))
  expect_equal(out$summary$n_max_ties, rep(0L, 3))
  expect_true(all(out$details$change_type == "unchanged"))
  expect_equal(out$summary$inclusion_prop, c(1, 0, 1))
})

test_that("nonzero ties use the smallest original case ID", {
  loo <- edge_test_loo()
  loo$reduced_networks <- rep(list(list(graph = edge_test_graph(0, 0, -.20))), 3L)
  out <- calculate_edge_influence(loo)
  ab <- out$summary[out$summary$node1 == "A" & out$summary$node2 == "B", ]
  expect_equal(ab$n_max_ties, 3L)
  expect_equal(ab$most_influential_case, 1L)
})

test_that("legacy objects use either an explicit size or the diagnostic data", {
  loo <- edge_test_loo()
  expected <- calculate_edge_influence(loo)
  expect_error(calculate_edge_influence(loo, n_total_cases = 4L), "conflicts")
  loo$n_total_cases <- NULL
  expect_error(calculate_edge_influence(loo), "Total sample size")
  expect_equal(calculate_edge_influence(loo, n_total_cases = 3L), expected)
  diagnostic <- structure(list(loo_validation = loo, data = matrix(0, 3L, 3L)),
                          class = "influenceDiagnostic")
  expect_equal(calculate_edge_influence(diagnostic), expected)
})

test_that("leave-multiple-out results are rejected", {
  loo <- edge_test_loo()
  class(loo) <- c("looMultiAnalysis", "list")
  expect_error(calculate_edge_influence(loo), "single-case")
  diagnostic <- structure(list(loo_validation = loo, data = matrix(0, 3L, 3L)),
                          class = "influenceDiagnostic")
  expect_error(calculate_edge_influence(diagnostic), "single-case")
})

test_that("one-edge results preserve dimensions and use exact zero", {
  loo <- edge_test_loo()
  loo$full_network$graph <- loo$full_network$graph[1:2, 1:2]
  loo$reduced_networks <- lapply(loo$reduced_networks, function(net) {
    list(graph = net$graph[1:2, 1:2])
  })
  out <- calculate_edge_influence(loo)
  expect_equal(nrow(out$summary), 1L)
  expect_equal(nrow(out$details), 3L)

  loo$case_ids <- loo$case_ids[1L]
  loo$n_cases <- 1L
  graph <- matrix(c(0, 1e-14, 1e-14, 0), 2L,
                  dimnames = dimnames(loo$full_network$graph))
  loo$reduced_networks <- list(list(graph = graph))
  expect_warning(out <- calculate_edge_influence(loo, require_complete = FALSE),
                 "Incomplete LOO")
  expect_equal(nrow(out$details), 1L)
  expect_true(is.na(out$summary$sd_loo_weight))
  expect_equal(out$summary$inclusion_prop, 1)
  expect_equal(out$details$change_type, "weight_change")
})

test_that("network labels take precedence over input-column labels", {
  loo <- edge_test_loo()
  loo$node_names <- c("x", "y", "z")
  out <- calculate_edge_influence(loo)
  expect_identical(unique(c(out$summary$node1, out$summary$node2)), c("A", "B", "C"))

  loo$full_network <- list(graph = unname(loo$full_network$graph), labels = c("A", "B", "C"))
  expect_equal(calculate_edge_influence(loo), out)
})

test_that("malformed case IDs and incompatible graphs are rejected", {
  loo <- edge_test_loo()
  loo$case_ids <- c(1L, 1L, 2L)
  expect_error(calculate_edge_influence(loo), "Invalid case IDs")
  loo <- edge_test_loo()
  loo$reduced_networks <- loo$reduced_networks[1:2]
  expect_error(calculate_edge_influence(loo), "Case IDs and reduced networks")

  loo <- edge_test_loo()
  reordered <- c(2L, 1L, 3L)
  loo$reduced_networks[[1L]]$graph <- loo$reduced_networks[[1L]]$graph[reordered, reordered]
  expect_error(calculate_edge_influence(loo), "Node order")
  loo <- edge_test_loo()
  loo$reduced_networks[[1L]]$graph[1L, 2L] <- NA_real_
  expect_error(calculate_edge_influence(loo), "Invalid network")
  loo$reduced_networks[[1L]]$graph[1L, 2L] <- 1
  expect_error(calculate_edge_influence(loo), "undirected")
})

test_that("edge inclusion plots show coverage and can include never-present edges", {
  loo <- edge_test_loo()
  loo$n_total_cases <- 10L
  loo$reduced_networks[[1L]]$graph <- edge_test_graph(0, 0, -.15)
  expect_warning(out <- calculate_edge_influence(loo, require_complete = FALSE),
                 "Incomplete LOO")

  plot <- edge_inclusion_plot(out)
  expect_s3_class(plot, "ggplot")
  expect_match(plot$labels$subtitle, "3 of 10")
  proportions <- tapply(plot$data$proportion, plot$data$edge, sum)
  expect_equal(as.numeric(proportions), c(1, 1))
  expect_equal(nrow(ggplot2::ggplot_build(plot)$data[[1L]]), 6L)

  all_edges <- edge_inclusion_plot(out, show_never_present = TRUE)
  expect_equal(nrow(ggplot2::ggplot_build(all_edges)$data[[1L]]), 9L)
  expect_error(edge_inclusion_plot(out, show_never_present = NA), "show_never_present")
})

test_that("edge influence plots handle reversed nodes, exact ties, and zero labels", {
  loo <- edge_test_loo()
  loo$n_total_cases <- 10L
  loo$reduced_networks <- rep(list(list(graph = edge_test_graph(0, 0, -.20))), 3L)
  expect_warning(out <- calculate_edge_influence(loo, require_complete = FALSE),
                 "Incomplete LOO")

  plot <- edge_influence_plot(out, "B", "A", largest_x = 2L)
  expect_s3_class(plot, "ggplot")
  expect_match(plot$labels$subtitle, "3 of 10")
  expect_identical(plot$data$case_id, c(3L, 1L, 2L))
  ggplot2::ggplot_build(plot)
  expect_equal(utils::tail(plot$layers, 1L)[[1L]]$data$case_id, c(1L, 2L))

  no_labels <- edge_influence_plot(out, "A", "B", largest_x = 0L)
  unchanged <- edge_influence_plot(out, "A", "C")
  expect_length(no_labels$layers, length(plot$layers) - 1L)
  expect_length(unchanged$layers, length(no_labels$layers))
  ggplot2::ggplot_build(no_labels)
  ggplot2::ggplot_build(unchanged)

  expect_error(edge_influence_plot(out, "A", "A"), "distinct")
  expect_error(edge_influence_plot(out, "A", "B", largest_x = -1L), "largest_x")
  expect_error(edge_influence_plot(out, "A", "missing"), "not found")
})
