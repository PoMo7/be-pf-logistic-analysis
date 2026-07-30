# Inspect confidential input structure without writing participant data -------

if (!requireNamespace("here", quietly = TRUE)) {
  stop(
    "Package 'here' is required. Run source('scripts/00_install_packages.R') first.",
    call. = FALSE
  )
}

project_root <- normalizePath(here::here(), winslash = "/", mustWork = TRUE)
config_path <- file.path(project_root, "config.R")

if (file.exists(config_path)) {
  sys.source(config_path, envir = .GlobalEnv)
}

raw_path <- trimws(Sys.getenv("BE_PF_RAW_DATA", unset = ""))
raw_path <- sub('^["\']', "", raw_path)
raw_path <- sub('["\']$', "", raw_path)

if (!nzchar(raw_path)) {
  stop(
    paste0(
      "BE_PF_RAW_DATA is empty. Run source('scripts/00_configure_local_data.R'). ",
      "Expected local configuration file: ", config_path
    ),
    call. = FALSE
  )
}
if (!file.exists(raw_path)) {
  stop(
    paste0(
      "The configured data file does not exist or is inaccessible: ",
      raw_path,
      ". Rerun source('scripts/00_configure_local_data.R')."
    ),
    call. = FALSE
  )
}

source(file.path(project_root, "scripts", "00_check_dependencies.R"), chdir = FALSE)
input_data <- read_confidential_input(raw_path)
import_problems <- attr(input_data, "import_problems")

irsd_source <- if ("IRSD" %in% names(input_data)) {
  "existing IRSD column"
} else {
  "will be derived from percsed4"
}

cat("Input file:", normalizePath(raw_path, winslash = "/"), "\n")
cat("Rows:", nrow(input_data), "\n")
cat("Columns:", ncol(input_data), "\n")
cat("Parsing issues:", if (is.null(import_problems)) 0L else nrow(import_problems), "\n\n")
cat("Canonical fields detected:\n")
cat("  participant_id:", "participant_id" %in% names(input_data), "\n")
cat("  neighid:", "neighid" %in% names(input_data), "\n")
cat("  disadvantage source:", irsd_source, "\n")
cat("  percsed4 available:", "percsed4" %in% names(input_data), "\n")
cat("  connectivity:", "envconnect41nb4" %in% names(input_data), "\n")
cat("  density:", "envresidens1nb4" %in% names(input_data), "\n")
cat("  land-use mix:", "envland2use51nb4" %in% names(input_data), "\n\n")

covariates <- intersect(
  c("sex4", "agecat4", "edu4", "empsitu4", "livarr4", "homeowner4"),
  names(input_data)
)
cat("Adjustment-variable availability:\n")
for (variable in covariates) {
  values <- normalise_category_values(input_data[[variable]])
  cat(
    "  ", variable,
    ": non-missing = ", sum(!is.na(values)),
    "; distinct = ", dplyr::n_distinct(values, na.rm = TRUE),
    "\n",
    sep = ""
  )
}

cat("\nFirst 40 column names:\n")
print(utils::head(names(input_data), 40L))

rm(input_data)
invisible(gc())
