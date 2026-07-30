required_packages <- c(
  "dplyr",
  "tidyr",
  "readr",
  "ggplot2",
  "tibble",
  "purrr",
  "forcats",
  "here",
  "sandwich",
  "scales",
  "writexl",
  "testthat"
)

missing_packages <- setdiff(required_packages, rownames(installed.packages()))
if (length(missing_packages) > 0L) {
  stop(
    paste0(
      "Missing required packages: ",
      paste(missing_packages, collapse = ", "),
      ". Run source('scripts/00_install_packages.R') first."
    ),
    call. = FALSE
  )
}

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(ggplot2)
  library(tibble)
  library(purrr)
  library(forcats)
  library(here)
  library(sandwich)
  library(writexl)
})

source(here::here("R", "functions.R"))

invisible(TRUE)
