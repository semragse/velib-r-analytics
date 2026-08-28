# Calcul des statistiques et indicateurs analytiques
#
# Ce module ne produit pas de graphiques : uniquement des tibbles resumes,
# consommes ensuite par run_analysis.R (graphiques) ou app.R (Shiny).

library(dplyr)
library(purrr)
library(tibble)

#' Evolution temporelle : disponibilite moyenne par horodatage
summarize_time_series <- function(df) {
  df %>%
    dplyr::group_by(observed_at) %>%
    dplyr::summarise(
      mean_bikes_available = mean(bikes_available, na.rm = TRUE),
      mean_occupancy_rate = mean(bike_occupancy_rate, na.rm = TRUE),
      n_stations = dplyr::n(),
      .groups = "drop"
    ) %>%
    dplyr::arrange(observed_at)
}

#' Disponibilite moyenne selon l'heure de la journee
summarize_by_hour <- function(df) {
  df %>%
    dplyr::group_by(hour) %>%
    dplyr::summarise(
      mean_bikes_available = mean(bikes_available, na.rm = TRUE),
      mean_occupancy_rate = mean(bike_occupancy_rate, na.rm = TRUE),
      n = dplyr::n(),
      .groups = "drop"
    ) %>%
    dplyr::arrange(hour)
}

#' Comparaison semaine vs week-end
summarize_weekday_weekend <- function(df) {
  df %>%
    dplyr::group_by(is_weekend) %>%
    dplyr::summarise(
      mean_bikes_available = mean(bikes_available, na.rm = TRUE),
      mean_occupancy_rate = mean(bike_occupancy_rate, na.rm = TRUE),
      n = dplyr::n(),
      .groups = "drop"
    )
}

#' Disponibilite / occupation par jour de semaine
summarize_by_weekday <- function(df) {
  df %>%
    dplyr::group_by(weekday) %>%
    dplyr::summarise(
      mean_bikes_available = mean(bikes_available, na.rm = TRUE),
      mean_occupancy_rate = mean(bike_occupancy_rate, na.rm = TRUE),
      n = dplyr::n(),
      .groups = "drop"
    )
}

#' Correlations descriptives entre meteo et disponibilite
#'
#' IMPORTANT : une correlation n'est pas une causalite. A interpreter avec prudence,
#' d'autant plus que la fiabilite statistique depend de la duree de collecte.
weather_correlation <- function(df) {
  vars <- c("temperature", "precipitation", "wind_speed", "humidity")
  purrr::map_dfr(vars, function(v) {
    complete <- df %>% dplyr::filter(!is.na(.data[[v]]), !is.na(bikes_available))
    tibble::tibble(
      variable_meteo = v,
      n_observations = nrow(complete),
      correlation_bikes_available = if (nrow(complete) >= 2) stats::cor(complete[[v]], complete$bikes_available) else NA_real_
    )
  })
}

#' Statistiques par station : capacite, disponibilite et occupation moyennes
summarize_stations <- function(df) {
  df %>%
    dplyr::group_by(station_id, station_name) %>%
    dplyr::summarise(
      capacity = dplyr::first(capacity),
      mean_bikes_available = mean(bikes_available, na.rm = TRUE),
      mean_occupancy_rate = mean(bike_occupancy_rate, na.rm = TRUE),
      pct_low_occupancy = mean(bike_occupancy_rate < OCCUPANCY_LOW_THRESHOLD, na.rm = TRUE) * 100,
      pct_high_occupancy = mean(bike_occupancy_rate > OCCUPANCY_HIGH_THRESHOLD, na.rm = TRUE) * 100,
      n_observations = dplyr::n(),
      .groups = "drop"
    )
}

#' Top N stations selon une metrique (asc = TRUE pour les moins disponibles)
top_stations <- function(station_summary, metric, n = 10, asc = TRUE) {
  station_summary %>%
    dplyr::arrange(if (asc) .data[[metric]] else dplyr::desc(.data[[metric]])) %>%
    utils::head(n)
}
