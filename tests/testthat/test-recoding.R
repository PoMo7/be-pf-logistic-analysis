testthat::test_that("Highest values are assigned to walkability quintile 1", {
  x <- 1:100
  q <- highest_first_quintile(x)

  testthat::expect_equal(as.character(q[100]), "1")
  testthat::expect_equal(as.character(q[1]), "5")
  testthat::expect_equal(levels(q), as.character(1:5))
})

testthat::test_that("Binary outcome convention is stable or improved equals 1", {
  pfdec <- c(-10, -0.1, 0, 0.1, 10)
  pfcha2 <- dplyr::if_else(pfdec < 0, 0L, 1L)
  testthat::expect_equal(pfcha2, c(0L, 0L, 1L, 1L, 1L))
})


testthat::test_that("IRSD derived from percsed4 has the intended direction", {
  percsed4 <- 1:100
  irsd <- derive_irsd_from_percsed4(percsed4)

  testthat::expect_equal(irsd[100], 1L)
  testthat::expect_equal(irsd[1], 5L)
  testthat::expect_true(all(stats::na.omit(irsd) %in% 1:5))
})

testthat::test_that("IRSD derivation preserves missing values", {
  percsed4 <- c(1:10, NA_real_)
  irsd <- derive_irsd_from_percsed4(percsed4)
  testthat::expect_true(is.na(irsd[11]))
})
