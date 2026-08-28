# Creation des variables analytiques : calendrier, occupation, fusion meteo

library(dplyr)
library(lubridate)

#' Ajoute les variables calendaires derivees d'une colonne datetime
add_calendar_vars <- function(df, datetime_col = "observed_at") {
  dt <- df[[datetime_col]]
  df %>%
    dplyr::mutate(
      year = lubridate::year(dt),
      month = lubridate::month(dt),
      week = lubridate::isoweek(dt),
      day = lubridate::day(dt),
      weekday = lubridate::wday(dt, label = TRUE, abbr = FALSE, week_start = 1),
      hour = lubridate::hour(dt),
      is_weekend = lubridate::wday(dt, week_start = 1) %in% c(6, 7)
    )
}

#' Calcule le taux d'occupation, en evitant la division par zero
compute_occupancy_rate <- function(df) {
  df %>%
    dplyr::mutate(
      bike_occupancy_rate = dplyr::if_else(
        !is.na(capacity) & capacity > 0,
        bikes_available / capacity,
        NA_real_
      )
    )
}

#' Associe chaque observation Velib' a la meteo de l'heure la plus proche (arrondi a l'heure inferieure)
merge_velib_weather <- function(velib_df, weather_df) {
  velib_df <- velib_df %>%
    dplyr::mutate(weather_join_time = lubridate::floor_date(observed_at, unit = "hour"))

  weather_df <- weather_df %>%
    dplyr::rename(weather_join_time = weather_time)

  dplyr::left_join(velib_df, weather_df, by = "weather_join_time")
}
