test_that("clean_velib convertit les dates au fuseau Europe/Paris", {
  raw <- tibble::tibble(
    station_id = "1", station_code = "1", station_name = "Test",
    latitude = 48.85, longitude = 2.35, capacity = 20,
    bikes_available = 5, mechanical_bikes = 3, ebikes_available = 2,
    docks_available = 15, station_status = "OPEN",
    observed_at = as.POSIXct("2026-08-28 10:00:00", tz = "UTC"),
    ingested_at = as.POSIXct("2026-08-28 10:05:00", tz = "UTC")
  )

  cleaned <- clean_velib(raw)

  expect_equal(attr(cleaned$observed_at, "tzone"), "Europe/Paris")
  # 10:00 UTC en ete = 12:00 Europe/Paris (UTC+2)
  expect_equal(lubridate::hour(cleaned$observed_at), 12)
})
