# Ingestion des donnees Velib' (GBFS temps reel, Smovengo)
#
# Le flux GBFS est un instantane temps reel : il ne contient pas d'historique.
# Pour constituer un dataset temporel, ce module doit etre appele periodiquement
# (voir R/collect_snapshot.R) et chaque appel ajoute une ligne par station.

library(httr2)
library(purrr)
library(tibble)
library(dplyr)
library(lubridate)

#' Recupere et parse un flux JSON GBFS Velib'
#'
#' @param url URL du flux GBFS (station_information ou station_status)
#' @return liste des stations (format brut, non transforme)
fetch_velib_json <- function(url) {
  req <- httr2::request(url)

  resp <- tryCatch(
    httr2::req_perform(req),
    error = function(e) {
      stop(sprintf(
        "Erreur lors de l'ingestion Velib' : impossible de contacter %s (%s)",
        url, conditionMessage(e)
      ), call. = FALSE)
    }
  )

  status <- httr2::resp_status(resp)
  if (status != 200) {
    stop(sprintf(
      "Erreur lors de l'ingestion Velib' : la source a repondu avec le code HTTP %d (%s)",
      status, url
    ), call. = FALSE)
  }

  body <- httr2::resp_body_json(resp, simplifyVector = FALSE)

  stations <- body$data$stations
  if (is.null(stations) || length(stations) == 0) {
    stop("Erreur lors de l'ingestion Velib' : la source n'a pas retourne de donnees.", call. = FALSE)
  }

  stations
}

#' Transforme la liste brute station_information en tibble
parse_station_information <- function(stations_list) {
  purrr::map_dfr(stations_list, function(s) {
    tibble::tibble(
      station_id   = as.character(s$station_id %||% NA),
      station_code = as.character(s$stationCode %||% NA),
      station_name = as.character(s$name %||% NA),
      latitude     = as.numeric(s$lat %||% NA),
      longitude    = as.numeric(s$lon %||% NA),
      capacity     = as.numeric(s$capacity %||% NA)
    )
  })
}

#' Transforme la liste brute station_status en tibble
parse_station_status <- function(stations_list) {
  purrr::map_dfr(stations_list, function(s) {
    mechanical <- NA_real_
    ebike <- NA_real_
    bike_types <- s$num_bikes_available_types
    if (!is.null(bike_types)) {
      for (bt in bike_types) {
        if (!is.null(bt$mechanical)) mechanical <- as.numeric(bt$mechanical)
        if (!is.null(bt$ebike)) ebike <- as.numeric(bt$ebike)
      }
    }

    tibble::tibble(
      station_code    = as.character(s$stationCode %||% NA),
      bikes_available = as.numeric(s$num_bikes_available %||% NA),
      mechanical_bikes = mechanical,
      ebikes_available = ebike,
      docks_available = as.numeric(s$num_docks_available %||% NA),
      is_installed    = as.numeric(s$is_installed %||% NA),
      is_returning     = as.numeric(s$is_returning %||% NA),
      is_renting       = as.numeric(s$is_renting %||% NA),
      last_reported    = as.numeric(s$last_reported %||% NA)
    )
  })
}

#' Ingestion complete Velib' : recupere, joint et standardise les donnees
#'
#' @param info_url URL du flux station_information
#' @param status_url URL du flux station_status
#' @return tibble standardise avec une ligne par station, pret pour le nettoyage
ingest_velib <- function(info_url = VELIB_STATION_INFO_URL,
                          status_url = VELIB_STATION_STATUS_URL) {
  raw_info <- fetch_velib_json(info_url)
  raw_status <- fetch_velib_json(status_url)

  info <- parse_station_information(raw_info)
  status <- parse_station_status(raw_status)

  combined <- dplyr::inner_join(info, status, by = "station_code")

  if (nrow(combined) == 0) {
    stop("Erreur lors de l'ingestion Velib' : la jointure information/statut n'a produit aucune ligne.", call. = FALSE)
  }

  combined %>%
    dplyr::mutate(
      station_status = dplyr::case_when(
        is_installed == 1 & is_renting == 1 & is_returning == 1 ~ "OPEN",
        is_installed == 0 ~ "CLOSED",
        TRUE ~ "UNKNOWN"
      ),
      observed_at = lubridate::with_tz(
        as.POSIXct(last_reported, origin = "1970-01-01", tz = "UTC"),
        tzone = PROJECT_TIMEZONE
      ),
      ingested_at = lubridate::with_tz(Sys.time(), tzone = PROJECT_TIMEZONE)
    ) %>%
    dplyr::select(
      station_id, station_code, station_name, latitude, longitude, capacity,
      bikes_available, mechanical_bikes, ebikes_available, docks_available,
      station_status, observed_at, ingested_at
    )
}
