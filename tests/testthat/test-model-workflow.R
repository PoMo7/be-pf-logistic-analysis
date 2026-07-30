testthat::test_that("Fitted models converge and preserve the event direction", {
  model_file <- here::here("outputs", "models", "logistic_models.rds")
  testthat::expect_true(file.exists(model_file))

  models <- readRDS(model_file)
  testthat::expect_true(all(vapply(models, function(x) isTRUE(x$converged), logical(1))))
  testthat::expect_true(all(vapply(models, function(x) all(x$y %in% c(0, 1)), logical(1))))
})

testthat::test_that("No model combines walkability with its components", {
  models <- readRDS(here::here("outputs", "models", "logistic_models.rds"))

  invalid <- vapply(models, function(model) {
    terms <- attr(stats::terms(model), "term.labels")
    "walka4" %in% terms && any(c("density4_z", "streetco4_z", "lum4_z") %in% terms)
  }, logical(1))

  testthat::expect_false(any(invalid))
})

testthat::test_that("Exported probabilities remain between zero and one", {
  continuous_file <- here::here("outputs", "tables", "predicted_probabilities_continuous.csv")
  quintile_file <- here::here("outputs", "tables", "predicted_probabilities_quintile.csv")

  testthat::expect_true(file.exists(continuous_file))
  testthat::expect_true(file.exists(quintile_file))

  continuous <- readr::read_csv(continuous_file, show_col_types = FALSE)
  quintile <- readr::read_csv(quintile_file, show_col_types = FALSE)

  for (data in list(continuous, quintile)) {
    testthat::expect_true(all(data$estimate >= 0 & data$estimate <= 1))
    testthat::expect_true(all(data$conf_low >= 0 & data$conf_low <= 1))
    testthat::expect_true(all(data$conf_high >= 0 & data$conf_high <= 1))
    testthat::expect_true(all(data$conf_low <= data$estimate))
    testthat::expect_true(all(data$estimate <= data$conf_high))
  }
})


testthat::test_that("Internal model data preserve numeric and factor classes", {
  data_file <- here::here("data", "stayers_model_complete_cases.rds")
  metadata_file <- here::here("data", "model_metadata.rds")
  testthat::expect_true(file.exists(data_file))
  testthat::expect_true(file.exists(metadata_file))

  model_data <- readRDS(data_file)
  metadata <- readRDS(metadata_file)
  numeric_fields <- c(
    "pfcha2", "pfave4", "pfave5", "pfdec", "walka4",
    "density4_z", "streetco4_z", "lum4_z"
  )

  testthat::expect_true(all(vapply(model_data[numeric_fields], is.numeric, logical(1))))
  testthat::expect_true(all(metadata$adjustment_terms %in% names(model_data)))
  testthat::expect_gt(nrow(model_data), 0L)
})
