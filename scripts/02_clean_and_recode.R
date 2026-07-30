source("scripts/00_check_dependencies.R")

pf4_items <- c(
  "tdavig4", "tdamod4", "tdalif4", "tdasfs4", "tdaofs4",
  "tdaben4", "tdawkkm4", "tdawkhk4", "tdawkm4", "tdabath4"
)
pf5_items <- sub("4$", "5", pf4_items)

required_columns <- c(
  "participant_id", "neighid", pf4_items, pf5_items,
  "envconnect41nb4", "envresidens1nb4", "envland2use51nb4",
  "sex4", "agecat4", "edu4", "empsitu4", "livarr4",
  "homeowner4"
)

# Only genuinely quantitative variables are coerced to numeric. Categorical
# covariates remain as source codes/labels and are converted safely to factors
# below. This prevents valid HABITAT categories from being turned into NA by
# assumptions about their coding range.
numeric_columns <- c(
  pf4_items, pf5_items,
  "envconnect41nb4", "envresidens1nb4", "envland2use51nb4",
  "agecat4"
)

raw_path <- Sys.getenv("BE_PF_RAW_DATA", unset = "")

if (!nzchar(raw_path)) {
  stop(
    "BE_PF_RAW_DATA is not set. Run scripts/00_configure_local_data.R first.",
    call. = FALSE
  )
}
if (!file.exists(raw_path)) {
  stop("Authorised raw data file not found: ", raw_path, call. = FALSE)
}

raw_data <- read_confidential_input(raw_path)
import_problems <- attr(raw_data, "import_problems")
if (!is.null(import_problems) && nrow(import_problems) > 0L) {
  readr::write_csv(
    import_problems,
    here::here("outputs", "tables", "import_problems.csv")
  )
  warning(
    paste0(
      nrow(import_problems),
      " input parsing issue(s) were recorded in outputs/tables/import_problems.csv. ",
      "The analysis fields are validated separately below."
    ),
    call. = FALSE
  )
}
check_required_columns(raw_data, required_columns, "raw_data")

if (!("IRSD" %in% names(raw_data))) {
  check_required_columns(raw_data, "percsed4", "raw_data")
  numeric_columns <- c(numeric_columns, "percsed4")
} else {
  numeric_columns <- c(numeric_columns, "IRSD")
}

raw_data <- coerce_numeric_columns(raw_data, unique(numeric_columns))

if (!("IRSD" %in% names(raw_data))) {
  raw_data$IRSD <- derive_irsd_from_percsed4(raw_data$percsed4)
  message("IRSD derived from percsed4: 1 = most advantaged; 5 = most disadvantaged.")
} else if (!all(stats::na.omit(raw_data$IRSD) %in% 1:5)) {
  stop("Existing IRSD must contain only values 1-5 or NA.", call. = FALSE)
}

raw_data$participant_id <- trimws(as.character(raw_data$participant_id))
raw_data$neighid <- trimws(as.character(raw_data$neighid))

if (any(is.na(raw_data$participant_id) | raw_data$participant_id == "")) {
  stop("participant_id contains missing or blank values.", call. = FALSE)
}
if (anyDuplicated(raw_data$participant_id) > 0L) {
  stop("participant_id contains duplicates.", call. = FALSE)
}
if (any(is.na(raw_data$neighid) | raw_data$neighid == "")) {
  stop("neighid contains missing or blank values.", call. = FALSE)
}

# Eligibility: Wave 4 age category 5 or above, followed by exclusion of
# neighbourhoods represented by fewer than five eligible participants.
eligible <- raw_data |>
  dplyr::filter(!is.na(agecat4), agecat4 >= 5L) |>
  dplyr::add_count(neighid, name = "neighbourhood_n") |>
  dplyr::filter(neighbourhood_n >= 5L) |>
  dplyr::select(-neighbourhood_n)

if (nrow(eligible) == 0L) {
  stop("No observations remain after the age and neighbourhood eligibility filters.", call. = FALSE)
}

stayers_analysis <- eligible |>
  dplyr::mutate(
    pfave4 = score_pf10(dplyr::pick(dplyr::everything()), pf4_items, min_answered = 5L),
    pfave5 = score_pf10(dplyr::pick(dplyr::everything()), pf5_items, min_answered = 5L),
    pfdec = pfave5 - pfave4,
    pfcha2 = dplyr::if_else(
      is.na(pfdec),
      NA_integer_,
      dplyr::if_else(pfdec < 0, 0L, 1L)
    ),
    streetco4_z = standardise_numeric(envconnect41nb4, "envconnect41nb4"),
    density4_z = standardise_numeric(envresidens1nb4, "envresidens1nb4"),
    lum4_z = standardise_numeric(envland2use51nb4, "envland2use51nb4"),
    walka4 = streetco4_z + density4_z + lum4_z,
    walka4q = highest_first_quintile(walka4),

    # Known labels are used only when every observed source code fits the
    # proposed map. Otherwise the original categories are retained as stable
    # "Code X" factor levels instead of being discarded as missing.
    sex0_recode = make_adjustment_factor(
      sex4,
      "sex4",
      code_labels = c("1" = "Male", "2" = "Female"),
      preferred_reference = "Male"
    ),
    agecat4_recode = make_adjustment_factor(
      agecat4,
      "agecat4",
      code_labels = c("5" = "60-64", "6" = "65-69", "7" = "70-74"),
      preferred_reference = "60-64"
    ),
    edu4_recode = make_adjustment_factor(
      edu4,
      "edu4",
      code_labels = c(
        "1" = "Secondary or less",
        "2" = "Trade/certificate",
        "3" = "Bachelor or higher"
      ),
      preferred_reference = "Secondary or less"
    ),
    empsitu4_recode = make_adjustment_factor(
      empsitu4,
      "empsitu4",
      code_labels = c(
        "1" = "Employed",
        "2" = "Retired",
        "3" = "Not employed"
      ),
      preferred_reference = "Employed"
    ),
    livarr4_recode = make_adjustment_factor(
      livarr4,
      "livarr4",
      code_labels = c(
        "1" = "Couple, no children",
        "2" = "Single with children/others",
        "3" = "Living alone, no children",
        "4" = "Other"
      ),
      preferred_reference = "Couple, no children"
    ),
    homeowner4_recode = make_adjustment_factor(
      homeowner4,
      "homeowner4",
      code_labels = c("1" = "Homeowner", "2" = "Non-homeowner"),
      preferred_reference = "Homeowner"
    ),
    IRSD = factor(IRSD, levels = 1:5)
  )

exposure_variables <- c(
  "walka4", "walka4q", "density4_z", "streetco4_z", "lum4_z"
)
core_adjustments <- c(
  "pfave4", "sex0_recode", "agecat4_recode", "edu4_recode", "IRSD"
)
optional_adjustments <- c(
  "empsitu4_recode", "livarr4_recode", "homeowner4_recode"
)
all_candidate_adjustments <- c(core_adjustments, optional_adjustments)

report_variables <- c("pfcha2", exposure_variables, all_candidate_adjustments)
missingness_report <- summarise_model_variable(stayers_analysis, report_variables)
readr::write_csv(
  missingness_report,
  here::here("outputs", "tables", "model_variable_missingness.csv")
)

is_usable_adjustment <- function(x) {
  observed <- x[!is.na(x)]
  if (length(observed) == 0L) {
    return(FALSE)
  }
  if (is.numeric(x)) {
    return(dplyr::n_distinct(observed) >= 2L)
  }
  dplyr::n_distinct(observed) >= 2L
}

usable_adjustments <- all_candidate_adjustments[
  vapply(stayers_analysis[all_candidate_adjustments], is_usable_adjustment, logical(1))
]
unusable_adjustments <- setdiff(all_candidate_adjustments, usable_adjustments)

if (length(unusable_adjustments) > 0L) {
  warning(
    paste0(
      "Adjustment variables with no usable variation were omitted: ",
      paste(unusable_adjustments, collapse = ", ")
    ),
    call. = FALSE
  )
}

# Core adjustments are retained whenever they contain usable variation.
retained_adjustments <- usable_adjustments
omitted_for_sample_size <- character()
minimum_target_rows <- min(100L, max(30L, floor(0.10 * nrow(stayers_analysis))))

build_model_sample <- function(adjustments) {
  selected <- c(
    "participant_id", "neighid", "pfcha2", "pfave5", "pfdec",
    exposure_variables, adjustments
  )

  sample <- stayers_analysis |>
    dplyr::select(dplyr::all_of(unique(selected))) |>
    tidyr::drop_na() |>
    dplyr::add_count(neighid, name = "complete_case_neighbourhood_n") |>
    dplyr::filter(complete_case_neighbourhood_n >= 5L) |>
    dplyr::select(-complete_case_neighbourhood_n) |>
    droplevels()

  sample
}

stayers_model <- build_model_sample(retained_adjustments)

# Optional adjustments are removed only when their joint missingness leaves an
# unusably small model sample. Every omission is documented locally.
while (
  nrow(stayers_model) < minimum_target_rows &&
  any(optional_adjustments %in% retained_adjustments)
) {
  removable <- intersect(optional_adjustments, retained_adjustments)
  candidate_samples <- lapply(removable, function(variable) {
    build_model_sample(setdiff(retained_adjustments, variable))
  })
  candidate_sizes <- vapply(candidate_samples, nrow, integer(1))
  remove_variable <- removable[[which.max(candidate_sizes)]]

  retained_adjustments <- setdiff(retained_adjustments, remove_variable)
  omitted_for_sample_size <- c(omitted_for_sample_size, remove_variable)
  stayers_model <- build_model_sample(retained_adjustments)
}

# Remove any adjustment that has only one observed level after complete-case
# and neighbourhood filtering, then rebuild once more.
repeat {
  one_level <- retained_adjustments[vapply(
    stayers_model[retained_adjustments],
    function(x) dplyr::n_distinct(x, na.rm = TRUE) < 2L,
    logical(1)
  )]
  if (length(one_level) == 0L) {
    break
  }
  retained_adjustments <- setdiff(retained_adjustments, one_level)
  unusable_adjustments <- unique(c(unusable_adjustments, one_level))
  stayers_model <- build_model_sample(retained_adjustments)
}

if (nrow(stayers_model) < 30L) {
  stop(
    paste0(
      "Fewer than 30 complete observations remain after cleaning. Review ",
      "outputs/tables/model_variable_missingness.csv. This is a data-coding ",
      "issue, not a modelling error."
    ),
    call. = FALSE
  )
}
if (dplyr::n_distinct(stayers_model$pfcha2) < 2L) {
  stop("The model sample does not contain both pfcha2 outcome categories.", call. = FALSE)
}
if (dplyr::n_distinct(stayers_model$neighid) < 2L) {
  stop("The model sample requires at least two neighbourhood clusters.", call. = FALSE)
}

adjustment_report <- tibble::tibble(
  variable = all_candidate_adjustments,
  role = ifelse(
    all_candidate_adjustments %in% core_adjustments,
    "Core adjustment",
    "Additional adjustment"
  ),
  included = all_candidate_adjustments %in% retained_adjustments,
  reason = dplyr::case_when(
    all_candidate_adjustments %in% retained_adjustments ~ "Included",
    all_candidate_adjustments %in% omitted_for_sample_size ~
      "Omitted because joint missingness produced an insufficient model sample",
    TRUE ~ "Omitted because no usable variation remained"
  )
)

readr::write_csv(
  adjustment_report,
  here::here("outputs", "tables", "adjustment_inclusion_report.csv")
)

model_metadata <- list(
  adjustment_terms = retained_adjustments,
  core_adjustments = core_adjustments,
  optional_adjustments = optional_adjustments,
  exposure_variables = exposure_variables,
  eligible_rows = nrow(stayers_analysis),
  model_rows = nrow(stayers_model),
  neighbourhoods = dplyr::n_distinct(stayers_model$neighid)
)

# RDS is the authoritative internal format because it preserves numeric and
# factor classes exactly. CSV copies are provided only for local inspection.
saveRDS(stayers_analysis, here::here("data", "stayers_analysis.rds"))
saveRDS(stayers_model, here::here("data", "stayers_model_complete_cases.rds"))
saveRDS(model_metadata, here::here("data", "model_metadata.rds"))

readr::write_csv(stayers_analysis, here::here("data", "stayers_analysis.csv"), na = "")
readr::write_csv(stayers_model, here::here("data", "stayers_model_complete_cases.csv"), na = "")

message("Eligible analysis rows: ", nrow(stayers_analysis))
message("Complete-case model rows: ", nrow(stayers_model))
message("Retained adjustment terms: ", paste(retained_adjustments, collapse = ", "))
