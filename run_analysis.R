# Analyses exploratoires et graphiques (Phase 4)
#
# Usage : Rscript run_analysis.R
# Lit data/processed/velib_weather_dataset.csv (genere par build_dataset.R),
# ecrit les tableaux dans outputs/tables/ et les graphiques dans outputs/figures/.

source("R/config.R")
source("R/helpers.R")
source("R/analysis.R")

library(dplyr)
library(readr)
library(lubridate)
library(ggplot2)

dataset <- readr::read_csv(
  file.path(PROCESSED_DIR, "velib_weather_dataset.csv"),
  show_col_types = FALSE
) %>%
  dplyr::mutate(
    observed_at = lubridate::with_tz(observed_at, tzone = PROJECT_TIMEZONE),
    weekday = factor(weekday, levels = c(
      "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"
    ))
  )

dir.create(file.path("outputs", "tables"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path("outputs", "figures"), recursive = TRUE, showWarnings = FALSE)

save_table <- function(tbl, name) {
  readr::write_csv(tbl, file.path("outputs", "tables", paste0(name, ".csv")))
}
save_plot <- function(plot, name, width = 8, height = 5) {
  ggplot2::ggsave(file.path("outputs", "figures", paste0(name, ".png")), plot, width = width, height = height, dpi = 150)
}

# --- Analyse 1 : evolution temporelle ---
time_series <- summarize_time_series(dataset)
save_table(time_series, "time_series")
p1 <- ggplot2::ggplot(time_series, ggplot2::aes(x = observed_at, y = mean_bikes_available)) +
  ggplot2::geom_line(color = "steelblue") +
  ggplot2::labs(title = "Evolution de la disponibilite moyenne des velos", x = "Date/heure", y = "Velos disponibles (moyenne)") +
  ggplot2::theme_minimal()
save_plot(p1, "01_evolution_temporelle")

# --- Analyse 2 : variation selon l'heure ---
by_hour <- summarize_by_hour(dataset)
save_table(by_hour, "by_hour")
p2 <- ggplot2::ggplot(by_hour, ggplot2::aes(x = hour, y = mean_bikes_available)) +
  ggplot2::geom_col(fill = "steelblue") +
  ggplot2::labs(title = "Disponibilite moyenne selon l'heure", x = "Heure", y = "Velos disponibles (moyenne)") +
  ggplot2::theme_minimal()
save_plot(p2, "02_disponibilite_par_heure")

# --- Analyse 3 : semaine vs week-end ---
weekday_weekend <- summarize_weekday_weekend(dataset)
save_table(weekday_weekend, "weekday_weekend")
p3 <- ggplot2::ggplot(weekday_weekend, ggplot2::aes(x = factor(is_weekend, labels = c("Semaine", "Week-end")), y = mean_occupancy_rate)) +
  ggplot2::geom_col(fill = "darkorange") +
  ggplot2::labs(title = "Taux d'occupation moyen : semaine vs week-end", x = NULL, y = "Taux d'occupation moyen") +
  ggplot2::theme_minimal()
save_plot(p3, "03_semaine_vs_weekend")

# --- Analyse 4 : jour de semaine ---
by_weekday <- summarize_by_weekday(dataset)
save_table(by_weekday, "by_weekday")
p4 <- ggplot2::ggplot(dataset, ggplot2::aes(x = weekday, y = bike_occupancy_rate)) +
  ggplot2::geom_boxplot(fill = "lightblue") +
  ggplot2::labs(title = "Taux d'occupation par jour de semaine", x = NULL, y = "Taux d'occupation") +
  ggplot2::theme_minimal() +
  ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 30, hjust = 1))
save_plot(p4, "04_occupation_par_jour")

# --- Analyse 5 : meteo ---
# Association descriptive uniquement : ne pas interpreter comme une causalite.
weather_cor <- weather_correlation(dataset)
save_table(weather_cor, "weather_correlation")

p5a <- ggplot2::ggplot(dataset, ggplot2::aes(x = temperature, y = bikes_available)) +
  ggplot2::geom_point(alpha = 0.3, color = "tomato") +
  ggplot2::geom_smooth(method = "lm", se = FALSE, color = "black") +
  ggplot2::labs(title = "Temperature vs velos disponibles (association descriptive)", x = "Temperature (C)", y = "Velos disponibles") +
  ggplot2::theme_minimal()
save_plot(p5a, "05a_temperature_vs_disponibilite")

p5b <- ggplot2::ggplot(dataset, ggplot2::aes(x = precipitation, y = bikes_available)) +
  ggplot2::geom_point(alpha = 0.3, color = "steelblue") +
  ggplot2::geom_smooth(method = "lm", se = FALSE, color = "black") +
  ggplot2::labs(title = "Precipitations vs velos disponibles (association descriptive)", x = "Precipitations (mm)", y = "Velos disponibles") +
  ggplot2::theme_minimal()
save_plot(p5b, "05b_precipitation_vs_disponibilite")

p5c <- ggplot2::ggplot(dataset, ggplot2::aes(x = wind_speed, y = bikes_available)) +
  ggplot2::geom_point(alpha = 0.3, color = "darkgreen") +
  ggplot2::geom_smooth(method = "lm", se = FALSE, color = "black") +
  ggplot2::labs(title = "Vent vs velos disponibles (association descriptive)", x = "Vitesse du vent (km/h)", y = "Velos disponibles") +
  ggplot2::theme_minimal()
save_plot(p5c, "05c_vent_vs_disponibilite")

# --- Analyse 6 : stations ---
station_summary <- summarize_stations(dataset)
save_table(station_summary, "station_summary")
save_table(top_stations(station_summary, "mean_bikes_available", 10, asc = TRUE), "top10_stations_moins_disponibles")
save_table(top_stations(station_summary, "mean_bikes_available", 10, asc = FALSE), "top10_stations_plus_disponibles")
save_table(top_stations(station_summary, "pct_low_occupancy", 10, asc = FALSE), "top10_stations_souvent_sous_20pct")

cat("Analyses terminees.\n")
cat("Tableaux : outputs/tables/\n")
cat("Graphiques : outputs/figures/\n")
