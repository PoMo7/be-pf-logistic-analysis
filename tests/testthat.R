source("scripts/00_check_dependencies.R")
testthat::test_dir(here::here("tests", "testthat"), reporter = "summary")
