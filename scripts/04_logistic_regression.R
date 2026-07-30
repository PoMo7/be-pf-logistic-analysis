source("scripts/00_check_dependencies.R")

model_path <- here::here("data", "stayers_model_complete_cases.rds")
metadata_path <- here::here("data", "model_metadata.rds")
if (!all(file.exists(c(model_path, metadata_path)))) {
  stop("Model dataset or metadata is missing. Run scripts/02_clean_and_recode.R first.", call. = FALSE)
}

model_data <- readRDS(model_path)
model_metadata <- readRDS(metadata_path)
adjustment_terms <- model_metadata$adjustment_terms


if (!setequal(unique(model_data$pfcha2), c(0L, 1L))) {
  stop("pfcha2 must contain both numeric values 0 and 1.", call. = FALSE)
}

make_adjusted_formula <- function(exposure) {
  stats::reformulate(c(exposure, adjustment_terms), response = "pfcha2")
}

model_formulas <- list(
  crude_walka = stats::reformulate("walka4", response = "pfcha2"),
  adjusted_walka = make_adjusted_formula("walka4"),
  adjusted_walka_quintile = make_adjusted_formula("walka4q"),
  adjusted_density = make_adjusted_formula("density4_z"),
  adjusted_connectivity = make_adjusted_formula("streetco4_z"),
  adjusted_land_use_mix = make_adjusted_formula("lum4_z")
)

# Guard against deterministic collinearity from combining the composite with components.
for (formula_name in names(model_formulas)) {
  formula_terms <- attr(stats::terms(model_formulas[[formula_name]]), "term.labels")
  contains_composite <- "walka4" %in% formula_terms
  contains_component <- any(c("density4_z", "streetco4_z", "lum4_z") %in% formula_terms)
  if (contains_composite && contains_component) {
    stop("A model combines walka4 with one or more component z-scores.", call. = FALSE)
  }
}

models <- purrr::map(model_formulas, fit_logistic_model, data = model_data)

invalid_model_objects <- names(models)[
  !vapply(models, inherits, logical(1), what = "glm")
]
if (length(invalid_model_objects) > 0L) {
  stop(
    "The following fitted objects are not glm models: ",
    paste(invalid_model_objects, collapse = ", "),
    call. = FALSE
  )
}

aliased_models <- names(models)[vapply(models, function(model) anyNA(stats::coef(model)), logical(1))]
if (length(aliased_models) > 0L) {
  stop(
    "Aliased coefficients detected in: ",
    paste(aliased_models, collapse = ", "),
    ". Check sparse factor levels or collinearity.",
    call. = FALSE
  )
}

coefficient_tables <- purrr::imap(
  models,
  ~ tidy_clustered_logit(.x, cluster = model_data$neighid) |>
    dplyr::mutate(model = .y, .before = 1)
)

performance_table <- purrr::imap_dfr(
  models,
  ~ model_performance(.x) |>
    dplyr::mutate(model = .y, .before = 1)
)

# Use explicit name-based indexing rather than passing model_diagnostics
# directly to imap_dfr. This avoids argument-dispatch ambiguity observed in
# some purrr/R combinations and guarantees that each object is a fitted glm.
diagnostic_table <- dplyr::bind_rows(
  lapply(names(models), function(model_name) {
    fitted_model <- models[[model_name]]
    model_diagnostics(
      fitted_model = fitted_model,
      model_name = model_name
    )
  })
)

if (any(!diagnostic_table$converged)) {
  stop("At least one logistic model failed to converge.", call. = FALSE)
}
if (any(diagnostic_table$maximum_absolute_coefficient > 20)) {
  warning("At least one coefficient exceeds 20 in absolute value; inspect sparse cells or separation.")
}

saveRDS(models, here::here("outputs", "models", "logistic_models.rds"))

workbook <- c(
  purrr::imap(coefficient_tables, ~ .x),
  list(model_performance = performance_table, model_diagnostics = diagnostic_table)
)
names(workbook) <- vapply(names(workbook), safe_sheet_name, character(1))

writexl::write_xlsx(
  workbook,
  here::here("outputs", "tables", "logistic_regression_results.xlsx")
)
readr::write_csv(
  dplyr::bind_rows(coefficient_tables),
  here::here("outputs", "tables", "logistic_regression_results.csv")
)
readr::write_csv(
  performance_table,
  here::here("outputs", "tables", "model_performance.csv")
)
readr::write_csv(
  diagnostic_table,
  here::here("outputs", "tables", "model_diagnostics.csv")
)

message("Logistic models fitted and exported.")
