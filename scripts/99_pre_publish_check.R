# Pre-publication confidentiality check ---------------------------------
# Run this after creating the local Git repository and before every push.

forbidden_extensions <- c(
  "csv", "tsv", "xlsx", "xls", "sav", "dta", "sas7bdat",
  "rds", "rda", "rdata", "parquet", "feather", "fst",
  "db", "sqlite", "sqlite3", "zip", "7z", "rar", "tar", "gz",
  "png", "jpg", "jpeg", "tif", "tiff", "pdf", "svg"
)

allowed_documentation <- c(
  "data-raw/README.md",
  "data/README.md",
  "outputs/README.md",
  "figures/README.md"
)

is_git_repo <- system2(
  "git",
  c("rev-parse", "--is-inside-work-tree"),
  stdout = FALSE,
  stderr = FALSE
) == 0L

if (!is_git_repo) {
  stop(
    "This folder is not yet a Git repository. Create/add it in GitHub Desktop, then rerun this check.",
    call. = FALSE
  )
}

tracked <- system2("git", c("ls-files"), stdout = TRUE, stderr = TRUE)
tracked <- gsub("\\\\", "/", tracked)

path_violation <- grepl("^(data-raw|data|outputs|figures)/", tracked) &
  !(tracked %in% allowed_documentation)

extension <- tolower(tools::file_ext(tracked))
extension_violation <- nzchar(extension) & extension %in% forbidden_extensions

violations <- sort(unique(tracked[path_violation | extension_violation]))

if (length(violations) > 0L) {
  stop(
    paste0(
      "CONFIDENTIALITY CHECK FAILED. Remove these tracked files before publishing:\n- ",
      paste(violations, collapse = "\n- ")
    ),
    call. = FALSE
  )
}

required_ignored_files <- c(
  "config.R",
  "data-raw/confidential-example.csv",
  "data/stayers_analysis.csv",
  "data/stayers_analysis.rds",
  "data/stayers_model_complete_cases.csv",
  "data/stayers_model_complete_cases.rds",
  "data/model_metadata.rds",
  "outputs/models/logistic_models.rds",
  "outputs/tables/logistic_regression_results.xlsx",
  "figures/predicted_probability_walkability.png"
)

ignore_status <- vapply(required_ignored_files, function(path) {
  status <- suppressWarnings(system2(
    "git",
    c("check-ignore", "--no-index", "-q", "--", shQuote(path)),
    stdout = FALSE,
    stderr = FALSE
  ))
  identical(status, 0L)
}, logical(1))

if (!all(ignore_status)) {
  stop(
    paste0(
      "CONFIDENTIALITY CHECK FAILED. .gitignore does not protect:\n- ",
      paste(required_ignored_files[!ignore_status], collapse = "\n- ")
    ),
    call. = FALSE
  )
}

message("Pre-publication confidentiality check passed: no prohibited files are tracked.")
