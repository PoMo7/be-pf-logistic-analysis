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

if (length(missing_packages) == 0L) {
  message("All required packages are already installed.")
} else {
  message("Installing: ", paste(missing_packages, collapse = ", "))
  install.packages(
    missing_packages,
    dependencies = c("Depends", "Imports", "LinkingTo")
  )
}
