# Ingestion des donnees meteo (Open-Meteo, source ouverte sans cle API)
#
# Le meme endpoint "forecast" fournit l'heure courante et les jours a venir,
# avec un parametre past_days pour recuperer aussi un court historique recent.
# Pour un historique plus lointain, utiliser l'API "archive" (WEATHER_ARCHIVE_URL).

library(httr2)
library(tibble)
library(lubridate)

#' Recupere les donnees meteo horaires pour Paris
#'
#' @param latitude latitude du point de mesure
#' @param longitude longitude du point de mesure
#' @param past_days nombre de jours passes a inclure (0 = aujourd'hui seulement)
#' @param forecast_days nombre de jours a venir a inclure
#' @param base_url endpoint Open-Meteo a utiliser
#' @return tibble avec colonnes weather_time, temperature, precipitation, wind_speed, humidity
ingest_weather <- function(latitude = WEATHER_LATITUDE,
                            longitude = WEATHER_LONGITUDE,
                            past_days = 0,
                            forecast_days = 1,
                            base_url = WEATHER_FORECAST_URL) {
  req <- httr2::request(base_url) %>%
    httr2::req_url_query(
      latitude = latitude,
      longitude = longitude,
      hourly = paste(WEATHER_HOURLY_VARS, collapse = ","),
      timezone = PROJECT_TIMEZONE,
      past_days = past_days,
      forecast_days = forecast_days
    )

  resp <- tryCatch(
    httr2::req_perform(req),
    error = function(e) {
      stop(sprintf(
        "Erreur lors de l'ingestion meteo : impossible de contacter %s (%s)",
        base_url, conditionMessage(e)
      ), call. = FALSE)
    }
  )

  status <- httr2::resp_status(resp)
  if (status != 200) {
    stop(sprintf(
      "Erreur lors de l'ingestion meteo : la source a repondu avec le code HTTP %d",
      status
    ), call. = FALSE)
  }

  body <- httr2::resp_body_json(resp, simplifyVector = TRUE)
  hourly <- body$hourly

  if (is.null(hourly) || is.null(hourly$time) || length(hourly$time) == 0) {
    stop("Erreur lors de l'ingestion meteo : la source n'a pas retourne de donnees.", call. = FALSE)
  }

  tibble::tibble(
    weather_time = lubridate::ymd_hm(hourly$time, tz = PROJECT_TIMEZONE),
    temperature = as.numeric(hourly$temperature_2m %||% NA),
    precipitation = as.numeric(hourly$precipitation %||% NA),
    wind_speed = as.numeric(hourly$wind_speed_10m %||% NA),
    humidity = as.numeric(hourly$relative_humidity_2m %||% NA)
  )
}
