testthat::test_that("common HABITAT aliases are mapped to canonical names", {
  sample_data <- tibble::tibble(
    ID = c("1", "2"),
    habneigh1 = c("10", "10"),
    percsed4 = c("20", "80"),
    streetco = c("0.1", "0.2"),
    density = c("10", "20"),
    lum = c("0.3", "0.4")
  )

  mapped <- canonicalise_habitat_columns(sample_data)
  testthat::expect_true(all(c(
    "participant_id", "neighid", "percsed4",
    "envconnect41nb4", "envresidens1nb4", "envland2use51nb4"
  ) %in% names(mapped)))
  testthat::expect_false("IRSD" %in% names(mapped))
})

testthat::test_that("an existing IRSD column is accepted", {
  sample_data <- tibble::tibble(
    ID = c("1", "2"),
    habneigh1 = c("10", "10"),
    IRSD = c("1", "2"),
    streetco = c("0.1", "0.2"),
    density = c("10", "20"),
    lum = c("0.3", "0.4")
  )

  mapped <- canonicalise_habitat_columns(sample_data)
  testthat::expect_true("IRSD" %in% names(mapped))
})

testthat::test_that("numeric parsing is explicit and strict", {
  sample_data <- tibble::tibble(x = c("1", "2", NA_character_))
  parsed <- coerce_numeric_columns(sample_data, "x")
  testthat::expect_type(parsed$x, "double")
  testthat::expect_equal(parsed$x[1:2], c(1, 2))
})


testthat::test_that("Unknown categorical codes are preserved rather than discarded", {
  x <- c("1", "2", "4", NA_character_)
  result <- make_adjustment_factor(
    x,
    "edu4",
    code_labels = c(
      "1" = "Secondary or less",
      "2" = "Trade/certificate",
      "3" = "Bachelor or higher"
    )
  )

  testthat::expect_equal(sum(is.na(result)), 1L)
  testthat::expect_equal(levels(result), c("Code 1", "Code 2", "Code 4"))
})

testthat::test_that("Known categorical codes receive descriptive labels", {
  result <- make_adjustment_factor(
    c("1", "2", "1"),
    "sex4",
    code_labels = c("1" = "Male", "2" = "Female"),
    preferred_reference = "Male"
  )

  testthat::expect_equal(levels(result), c("Male", "Female"))
  testthat::expect_false(any(is.na(result)))
})
