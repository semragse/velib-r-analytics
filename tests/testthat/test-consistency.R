test_that("check_velib_consistency detecte les valeurs negatives et incoherentes", {
  df <- tibble::tibble(
    capacity = c(20, -5, 20),
    bikes_available = c(5, 3, 25),
    docks_available = c(15, 17, -1),
    latitude = c(48.85, 48.85, 200),
    longitude = c(2.35, 2.35, 2.35)
  )

  result <- check_velib_consistency(df)

  expect_false(result$is_valid_capacity[2]) # capacite negative
  expect_false(result$is_valid_docks[3]) # places negatives
  expect_false(result$is_valid_coords[3]) # latitude hors bornes
  expect_false(result$is_within_capacity[3]) # 25 velos > 20 de capacite
  expect_true(result$is_within_capacity[1])
})
