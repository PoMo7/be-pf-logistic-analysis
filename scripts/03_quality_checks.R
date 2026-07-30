source("scripts/00_check_dependencies.R")

analysis_path <- here::here("data", "stayers_analysis.rds")
model_path <- here::here("data", "stayers_model_complete_cases.rds")
metadata_path <- here::here("data", "model_metadata.rds")

if (!all(file.exists(c(analysis_path, model_path, metadata_path)))) {
  stop("Cleaned RDS files are missing. Run scripts/02_clean_and_recode.R first.", call. = FALSE)
}

analysis_data <- readRDS(analysis_path)
model_data <- readRDS(model_path)
model_metadata <- readRDS(metadata_path)

if (nrow(model_data) == 0L) {
  stop("The model dataset is empty.", call. = FALSE)
}

numeric_model_fields <- c(
  "pfcha2", "pfave4", "pfave5", "pfdec", "walka4",
  "density4_z", "streetco4_z", "lum4_z"
)
non_numeric_fields <- numeric_model_fields[
  !vapply(model_data[numeric_model_fields], is.numeric, logical(1))
]

neighbourhood_counts <- table(model_data$neighid)

checks <- list(
  no_duplicate_participants = anyDuplicated(analysis_data$participant_id) == 0L,
  pfave4_in_range = all(
    dplyr::between(analysis_data$pfave4, 0, 100) | is.na(analysis_data$pfave4)
  ),
  pfave5_in_range = all(
    dplyr::between(analysis_data$pfave5, 0, 100) | is.na(analysis_data$pfave5)
  ),
  outcome_binary = setequal(
    sort(unique(stats::na.omit(model_data$pfcha2))),
    c(0, 1)
  ),
  model_data_complete = sum(is.na(model_data)) == 0L,
  model_numeric_types_preserved = length(non_numeric_fields) == 0L,
  minimum_neighbourhood_size = length(neighbourhood_counts) > 0L &&
    min(neighbourhood_counts) >= 5L,
  at_least_two_neighbourhoods = dplyr::n_distinct(model_data$neighid) >= 2L,
  walkability_identity = isTRUE(all.equal(
    model_data$walka4,
    model_data$density4_z + model_data$streetco4_z + model_data$lum4_z,
    tolerance = 1e-10
  )),
  walkability_q1_reference = is.factor(model_data$walka4q) &&
    levels(model_data$walka4q)[1L] == "1",
  irsd_1_reference = is.factor(model_data$IRSD) &&
    levels(model_data$IRSD)[1L] == "1",
  irsd_direction = if ("percsed4" %in% names(analysis_data)) {
    category_medians <- analysis_data |>
      dplyr::filter(!is.na(percsed4), !is.na(IRSD)) |>
      dplyr::group_by(IRSD) |>
      dplyr::summarise(median_percsed4 = stats::median(percsed4), .groups = "drop") |>
      dplyr::arrange(as.integer(as.character(IRSD)))

    nrow(category_medians) < 2L ||
      all(diff(category_medians$median_percsed4) <= 0)
  } else {
    TRUE
  },
  adjustment_metadata_matches = all(
    model_metadata$adjustment_terms %in% names(model_data)
  )
)

failed_checks <- names(checks)[!unlist(checks)]
if (length(failed_checks) > 0L) {
  details <- if ("model_numeric_types_preserved" %in% failed_checks) {
    paste0(" Non-numeric fields: ", paste(non_numeric_fields, collapse = ", "), ".")
  } else {
    ""
  }
  stop(
    "Quality checks failed: ",
    paste(failed_checks, collapse = ", "),
    ".",
    details,
    call. = FALSE
  )
}

quality_report <- tibble::tibble(
  check = names(checks),
  passed = unname(unlist(checks))
)
readr::write_csv(
  quality_report,
  here::here("outputs", "tables", "quality_checks.csv")
)

message("All quality checks passed.")
