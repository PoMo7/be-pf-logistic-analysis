testthat::test_that("PF-10 item recoding is correct", {
  toy <- as.data.frame(matrix(c(
    rep(1, 10),
    rep(2, 10),
    rep(3, 10)
  ), nrow = 3, byrow = TRUE))
  names(toy) <- paste0("item", 1:10)

  result <- score_pf10(toy, names(toy))
  testthat::expect_equal(result, c(0, 50, 100))
})

testthat::test_that("PF-10 missing items use the participant mean", {
  toy <- as.data.frame(matrix(3, nrow = 1, ncol = 10))
  names(toy) <- paste0("item", 1:10)
  toy[1, 1:2] <- NA

  result <- score_pf10(toy, names(toy), min_answered = 5)
  testthat::expect_equal(result, 100)
})

testthat::test_that("PF-10 requires at least five answered items", {
  toy <- as.data.frame(matrix(NA_integer_, nrow = 1, ncol = 10))
  names(toy) <- paste0("item", 1:10)
  toy[1, 1:4] <- 3L

  result <- score_pf10(toy, names(toy), min_answered = 5)
  testthat::expect_true(is.na(result))
})

testthat::test_that("Non-standard PF-10 values are treated as missing", {
  toy <- as.data.frame(matrix(3, nrow = 1, ncol = 10))
  names(toy) <- paste0("item", 1:10)
  toy$item1 <- 9

  result <- testthat::expect_warning(
    score_pf10(toy, names(toy)),
    "treated as missing"
  )
  testthat::expect_equal(result, 100)
})
