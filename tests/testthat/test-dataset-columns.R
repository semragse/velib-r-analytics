test_that("le dataset final possede les colonnes attendues", {
  velib <- tibble::tibble(
    station_id = "1", station_code = "1", station_name = "Test",
    latitude = 48.85, longitude = 2.35, capacity = 20,
    bikes_available = 5, mechanical_bikes = 3, ebikes_available = 2,
    docks_available = 15, station_status = "OPEN",
    observed_at = as.POSIXct("2026-08-28 12:00:00", tz = "Europe/Paris"),
    ingested_at = as.POSIXct("2026-08-28 12:05:00", tz = "Europe/Paris")
  )
  weather <- tibble::tibble(
    weather_time = as.POSIXct("2026-08-28 12:00:00", tz = "Europe/Paris"),
    temperature = 20, precipitation = 0, wind_speed = 10, humidity = 60
  )

  dataset <- velib %>%
    merge_velib_weather(weather) %>%
    add_calendar_vars(datetime_col = "observed_at") %>%
    compute_occupancy_rate()

  expected_cols <- c(
    "station_id", "station_name", "latitude", "longitude", "capacity",
    "bikes_available", "mechanical_bikes", "ebikes_available", "docks_available",
    "station_status", "observed_at", "year", "month", "week", "day", "weekday",
    "hour", "is_weekend", "bike_occupancy_rate"
  )

  expect_true(all(expected_cols %in% names(dataset)))
})
