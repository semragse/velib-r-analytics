# Script de collecte periodique (a lancer via une tache planifiee)
#
# Ce script prend un "instantane" Velib' + meteo a chaque execution et
# l'ajoute aux fichiers bruts du jour. A executer toutes les 15 minutes
# environ pour constituer un historique au fil du temps.
#
# Usage : Rscript collect_snapshot.R
# Doit etre lance depuis la racine du projet (velib-r-project/).

source("R/config.R")
source("R/helpers.R")
source("R/ingestion_velib.R")
source("R/ingestion_weather.R")

library(readr)
library(lubridate)

dir.create(RAW_VELIB_DIR, recursive = TRUE, showWarnings = FALSE)
dir.create(RAW_WEATHER_DIR, recursive = TRUE, showWarnings = FALSE)

run_timestamp <- lubridate::with_tz(Sys.time(), tzone = PROJECT_TIMEZONE)
today_str <- format(run_timestamp, "%Y-%m-%d")

log_msg <- function(...) {
  cat(sprintf("[%s] ", format(run_timestamp, "%Y-%m-%d %H:%M:%S")), ..., "\n")
}

# --- Velib' : on ajoute une ligne par station a chaque execution ---
velib_path <- file.path(RAW_VELIB_DIR, sprintf("velib_%s.csv", today_str))
tryCatch({
  velib_data <- ingest_velib()
  readr::write_csv(velib_data, velib_path, append = file.exists(velib_path))
  log_msg(sprintf("Velib' : %d stations enregistrees dans %s", nrow(velib_data), velib_path))
}, error = function(e) {
  log_msg("ECHEC ingestion Velib' :", conditionMessage(e))
})

# --- Meteo : l'API renvoie toutes les heures du jour, on ecrase le fichier du jour ---
weather_path <- file.path(RAW_WEATHER_DIR, sprintf("weather_%s.csv", today_str))
tryCatch({
  weather_data <- ingest_weather(past_days = 0, forecast_days = 1)
  readr::write_csv(weather_data, weather_path, append = FALSE)
  log_msg(sprintf("Meteo : %d heures enregistrees dans %s", nrow(weather_data), weather_path))
}, error = function(e) {
  log_msg("ECHEC ingestion meteo :", conditionMessage(e))
})
