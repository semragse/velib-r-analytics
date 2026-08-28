# Construit le dataset analytique a partir des donnees brutes collectees
#
# Usage : Rscript build_dataset.R
# A lancer depuis la racine du projet, apres avoir laisse collect_snapshot.R
# accumuler des observations dans data/raw/.

source("R/config.R")
source("R/helpers.R")
source("R/cleaning.R")
source("R/transformation.R")

library(dplyr)
library(readr)
library(lubridate)

cat("Chargement des donnees brutes...\n")
raw_velib <- load_raw_velib()
raw_weather <- load_raw_weather()

cat("Nettoyage...\n")
velib <- clean_velib(raw_velib)
weather <- clean_weather(raw_weather)

cat("\n--- Qualite des donnees Velib' (% NA) ---\n")
print(data_quality_report(velib))

velib <- check_velib_consistency(velib)
cat("\n--- Incoherences Velib' (comptes) ---\n")
cat(sprintf(
  "capacite invalide : %d | velos invalides : %d | places invalides : %d | coordonnees invalides : %d | velos > capacite : %d\n",
  sum(!velib$is_valid_capacity), sum(!velib$is_valid_bikes), sum(!velib$is_valid_docks),
  sum(!velib$is_valid_coords), sum(!velib$is_within_capacity)
))

cat("\nFusion Velib' + meteo, creation des variables derivees...\n")
dataset <- velib %>%
  merge_velib_weather(weather) %>%
  add_calendar_vars(datetime_col = "observed_at") %>%
  compute_occupancy_rate()

dir.create(PROCESSED_DIR, recursive = TRUE, showWarnings = FALSE)
output_path <- file.path(PROCESSED_DIR, "velib_weather_dataset.csv")
readr::write_csv(dataset, output_path)

cat("\n--- Resume du dataset analytique ---\n")
cat(sprintf("Fichier : %s\n", output_path))
cat(sprintf("Nombre d'observations : %d\n", nrow(dataset)))
cat(sprintf("Nombre de stations : %d\n", dplyr::n_distinct(dataset$station_id)))
cat(sprintf("Premiere observation : %s\n", format(min(dataset$observed_at, na.rm = TRUE))))
cat(sprintf("Derniere observation : %s\n", format(max(dataset$observed_at, na.rm = TRUE))))
