# Nettoyage et controle qualite des donnees brutes Velib' / meteo

library(dplyr)
library(readr)
library(lubridate)
library(purrr)

#' Charge et combine tous les fichiers bruts Velib' collectes
load_raw_velib <- function(dir = RAW_VELIB_DIR) {
  files <- list.files(dir, pattern = "^velib_.*\\.csv$", full.names = TRUE)
  if (length(files) == 0) {
    stop("Aucun fichier brut Velib' trouve dans ", dir, call. = FALSE)
  }
  purrr::map_dfr(files, readr::read_csv, show_col_types = FALSE)
}

#' Charge et combine tous les fichiers bruts meteo collectes
load_raw_weather <- function(dir = RAW_WEATHER_DIR) {
  files <- list.files(dir, pattern = "^weather_.*\\.csv$", full.names = TRUE)
  if (length(files) == 0) {
    stop("Aucun fichier brut meteo trouve dans ", dir, call. = FALSE)
  }
  purrr::map_dfr(files, readr::read_csv, show_col_types = FALSE)
}

#' Mesure le taux de valeurs manquantes par colonne
#'
#' @return tibble avec n_na et pct_na pour chaque colonne
data_quality_report <- function(df) {
  tibble::tibble(
    column = names(df),
    n_na = purrr::map_int(df, ~ sum(is.na(.x))),
    pct_na = round(100 * n_na / nrow(df), 2)
  )
}

#' Nettoie le dataset Velib' brut : types, doublons, fuseau horaire
clean_velib <- function(df) {
  df %>%
    dplyr::distinct() %>%
    dplyr::mutate(
      station_id = as.character(station_id),
      station_code = as.character(station_code),
      station_name = as.character(station_name),
      station_status = as.character(station_status),
      latitude = as.numeric(latitude),
      longitude = as.numeric(longitude),
      capacity = as.numeric(capacity),
      bikes_available = as.numeric(bikes_available),
      mechanical_bikes = as.numeric(mechanical_bikes),
      ebikes_available = as.numeric(ebikes_available),
      docks_available = as.numeric(docks_available),
      observed_at = lubridate::with_tz(observed_at, tzone = PROJECT_TIMEZONE),
      ingested_at = lubridate::with_tz(ingested_at, tzone = PROJECT_TIMEZONE)
    )
}

#' Nettoie le dataset meteo brut : types, doublons, fuseau horaire
clean_weather <- function(df) {
  df %>%
    dplyr::distinct() %>%
    dplyr::mutate(
      weather_time = lubridate::with_tz(weather_time, tzone = PROJECT_TIMEZONE),
      temperature = as.numeric(temperature),
      precipitation = as.numeric(precipitation),
      wind_speed = as.numeric(wind_speed),
      humidity = as.numeric(humidity)
    )
}

#' Mesure les incoherences du dataset Velib' sans supprimer de lignes
#'
#' Les colonnes booleennes ajoutees permettent de filtrer plus tard si besoin,
#' mais aucune ligne n'est retiree automatiquement (voir cahier des charges).
check_velib_consistency <- function(df) {
  df %>%
    dplyr::mutate(
      is_valid_capacity = !is.na(capacity) & capacity >= 0,
      is_valid_bikes = !is.na(bikes_available) & bikes_available >= 0,
      is_valid_docks = !is.na(docks_available) & docks_available >= 0,
      is_valid_coords = !is.na(latitude) & !is.na(longitude) &
        dplyr::between(latitude, -90, 90) & dplyr::between(longitude, -180, 180),
      is_within_capacity = is.na(capacity) | is.na(bikes_available) | bikes_available <= capacity
    )
}
