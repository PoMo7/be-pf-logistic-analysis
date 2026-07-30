# Complete confidential-data workflow ----------------------------------
#
# This public repository contains code only. The authorised input dataset
# must remain outside the Git repository and be supplied through config.R.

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
      "BE_PF_RAW_DATA is not configured. Run ",
      "source('scripts/00_configure_local_data.R') and select the authorised ",
      "dataset stored outside this repository."
    ),
    call. = FALSE
  )
}

if (!file.exists(raw_path)) {
  stop(
    paste0(
      "Authorised raw data file not found or inaccessible. Configured path: ",
      raw_path,
      ". Rerun source('scripts/00_configure_local_data.R')."
    ),
    call. = FALSE
  )
}

raw_normalised <- normalizePath(raw_path, winslash = "/", mustWork = TRUE)
repo_prefix <- paste0(tolower(project_root), "/")
if (startsWith(tolower(raw_normalised), repo_prefix)) {
  stop(
    paste0(
      "Confidential input data must be stored outside the Git repository. ",
      "Move the file to a secure external location and rerun the local setup."
    ),
    call. = FALSE
  )
}

source(file.path(project_root, "scripts", "00_check_dependencies.R"), chdir = FALSE)

# Git does not track empty directories, so recreate local ignored work folders.
for (path in c(
  here::here("data"),
  here::here("outputs", "models"),
  here::here("outputs", "tables"),
  here::here("figures")
)) {
  dir.create(path, recursive = TRUE, showWarnings = FALSE)
}

source(file.path(project_root, "scripts", "02_clean_and_recode.R"), chdir = FALSE)
source(file.path(project_root, "scripts", "03_quality_checks.R"), chdir = FALSE)
source(file.path(project_root, "scripts", "04_logistic_regression.R"), chdir = FALSE)
source(file.path(project_root, "scripts", "05_predicted_probabilities.R"), chdir = FALSE)
source(file.path(project_root, "tests", "testthat.R"), chdir = FALSE)

capture.output(
  utils::sessionInfo(),
  file = here::here("outputs", "tables", "session_info.txt")
)

message("BE & PF workflow completed successfully.")
message("Confidential data and generated outputs remain excluded by .gitignore.")
