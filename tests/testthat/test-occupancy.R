test_that("compute_occupancy_rate calcule correctement le taux d'occupation", {
  df <- tibble::tibble(capacity = c(20, 0, NA, 10), bikes_available = c(5, 3, 2, 10))
  result <- compute_occupancy_rate(df)

  expect_equal(result$bike_occupancy_rate[1], 0.25)
  expect_true(is.na(result$bike_occupancy_rate[2])) # capacite nulle -> pas de division par zero
  expect_true(is.na(result$bike_occupancy_rate[3])) # capacite manquante
  expect_equal(result$bike_occupancy_rate[4], 1)
})
