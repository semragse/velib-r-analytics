# Genere la presentation PowerPoint du projet (docs/presentation.pptx)
#
# Usage : Rscript generate_presentation.R
# Necessite d'avoir execute build_dataset.R et run_analysis.R au prealable
# (utilise le dataset et les tableaux/graphiques deja produits).

source("R/config.R")
source("R/helpers.R")

library(officer)
library(dplyr)
library(readr)

dataset <- readr::read_csv(file.path(PROCESSED_DIR, "velib_weather_dataset.csv"), show_col_types = FALSE)
weather_cor <- readr::read_csv(file.path("outputs", "tables", "weather_correlation.csv"), show_col_types = FALSE)
top_least <- readr::read_csv(file.path("outputs", "tables", "top10_stations_moins_disponibles.csv"), show_col_types = FALSE)
top_most <- readr::read_csv(file.path("outputs", "tables", "top10_stations_plus_disponibles.csv"), show_col_types = FALSE)

n_obs <- nrow(dataset)
n_stations <- dplyr::n_distinct(dataset$station_id)
period_start <- format(min(dataset$observed_at, na.rm = TRUE))
period_end <- format(max(dataset$observed_at, na.rm = TRUE))
mean_occupancy <- mean(dataset$bike_occupancy_rate, na.rm = TRUE) * 100
pct_na_capacity <- round(100 * mean(is.na(dataset$capacity)), 1)
pct_over_capacity <- round(100 * mean(!dataset$is_within_capacity, na.rm = TRUE), 1)

# ---------- Helpers ----------

new_deck <- function() officer::read_pptx()

add_title_slide <- function(doc, title, subtitle) {
  doc <- officer::add_slide(doc, layout = "Title Slide", master = "Office Theme")
  doc <- officer::ph_with(doc, value = title, location = officer::ph_location_type(type = "ctrTitle"))
  doc <- officer::ph_with(doc, value = subtitle, location = officer::ph_location_type(type = "subTitle"))
  doc
}

add_bullet_slide <- function(doc, title, bullets) {
  doc <- officer::add_slide(doc, layout = "Title and Content", master = "Office Theme")
  doc <- officer::ph_with(doc, value = title, location = officer::ph_location_type(type = "title"))
  doc <- officer::ph_with(doc, value = bullets, location = officer::ph_location_type(type = "body"))
  doc
}

add_image_slide <- function(doc, title, image_paths, img_width = 4.3, img_height = 2.7) {
  doc <- officer::add_slide(doc, layout = "Title Only", master = "Office Theme")
  doc <- officer::ph_with(doc, value = title, location = officer::ph_location_type(type = "title"))
  n <- length(image_paths)
  margin <- (10 - n * img_width) / (n + 1)
  for (i in seq_len(n)) {
    left <- margin + (i - 1) * (img_width + margin)
    doc <- officer::ph_with(
      doc,
      value = officer::external_img(image_paths[i], width = img_width, height = img_height),
      location = officer::ph_location(left = left, top = 2, width = img_width, height = img_height)
    )
  }
  doc
}

# ---------- Construction du deck ----------

doc <- new_deck()

# Diapo 1 - Titre
doc <- add_title_slide(
  doc,
  "Analyse de la mobilite urbaine a velo a Paris\na partir des donnees Velib' et meteorologiques",
  "Velib' Analytics -- Ingestion, nettoyage, analyse et dashboard en R\nMaster 2 Big Data & IA -- Module Programmation en langage R\n28 aout 2026"
)

# Diapo 2 - Contexte et objectifs
doc <- add_bullet_slide(doc, "Contexte et objectifs du projet", c(
  "TP / projet de module -- Master 2 Big Data & IA -- module Programmation en langage R",
  "Ce n'est ni un memoire, ni un projet de recherche",
  "Objectif principal : demontrer une utilisation complete et structuree de R (ingestion, nettoyage, transformation, analyse, visualisation, dashboard)",
  "Objectifs pedagogiques : structures de donnees et fonctions R, manipulation de donnees, analyse statistique, visualisation ggplot2/leaflet/DT, dashboard Shiny",
  "Le Machine Learning est optionnel et ne constitue pas le coeur du projet"
))

# Diapo 3 - Problematique
doc <- add_bullet_slide(doc, "Problematique", c(
  "Comment l'utilisation et la disponibilite des velos en libre-service a Paris varient-elles selon le temps, la localisation, le calendrier et les conditions meteorologiques ?",
  "Evolution dans le temps (heure, jour, semaine)",
  "Semaine vs week-end",
  "Stations les plus / moins disponibles",
  "Association avec la meteo (temperature, pluie, vent)"
))

# Diapo 4 - Sources de donnees
doc <- add_bullet_slide(doc, "Sources de donnees", c(
  "Velib' (GBFS temps reel -- Smovengo / transport.data.gouv.fr) : station_information.json + station_status.json",
  "Meteo (Open-Meteo, source ouverte sans cle API) : temperature, precipitations, vent, humidite (resolution horaire)",
  "Flux Velib' instantane, sans historique -> collecte continue via tache planifiee (15 min)",
  "URLs et formats verifies manuellement avant implementation -- aucune donnee inventee"
))

# Diapo 5 - Architecture
doc <- add_bullet_slide(doc, "Architecture du projet", c(
  "Donnees Velib' + Donnees meteo -> Ingestion -> Nettoyage -> Transformation -> Dataset analytique -> Analyse -> Visualisations -> Dashboard Shiny",
  "Scripts separes : ingestion_velib.R, ingestion_weather.R, cleaning.R, transformation.R, analysis.R",
  "Stack : dplyr, tidyr, readr, httr2, lubridate, ggplot2, leaflet, shiny, bslib, DT",
  "Architecture volontairement simple -- pas de Spark/Hadoop, pas de comparaison de modeles ML"
))

# Diapo 6 - Ingestion
doc <- add_bullet_slide(doc, "Ingestion des donnees", c(
  "ingest_velib() : recupere station_information + station_status, joint par stationCode, standardise les colonnes",
  "ingest_weather() : recupere les donnees horaires Open-Meteo",
  "Velib' ne fournit pas d'historique -> collect_snapshot.R execute toutes les 15 min (tache planifiee Windows)",
  "Gestion des erreurs explicite (URL inaccessible, reponse vide, HTTP different de 200)",
  sprintf("Donnees collectees a ce jour : %d observations, periode du %s au %s", n_obs, period_start, period_end)
))

# Diapo 7 - Nettoyage
doc <- add_bullet_slide(doc, "Nettoyage et controle qualite", c(
  "Conversion des types (identifiants en caractere, coordonnees/capacites en numerique, dates avec fuseau Europe/Paris)",
  "Suppression des doublons exacts",
  "Mesure du taux de valeurs manquantes par colonne (data_quality_report())",
  "Controles de coherence : capacite >= 0, velos >= 0, coordonnees valides, velos <= capacite -- mesures et documentes, pas supprimes automatiquement",
  sprintf("Constat sur les donnees actuelles : %.1f%% de capacite manquante, %.1f%% d'observations avec velos > capacite", pct_na_capacity, pct_over_capacity)
))

# Diapo 8 - Variables derivees
doc <- add_bullet_slide(doc, "Variables derivees et indicateurs", c(
  "Variables calendaires : year, month, week, day, weekday, hour, is_weekend",
  "Fusion meteo par heure (arrondi a l'heure inferieure)",
  "Taux d'occupation = bikes_available / capacity (protection contre la division par zero)",
  "Categories de couleur pour la carte : < 20% critique, 20-50% faible, 50-80% normale, > 80% elevee",
  "Seuils analytiques configurables dans R/config.R -- pas des seuils officiels"
))

# Diapo 9 - Resultats : analyse temporelle
doc <- add_image_slide(doc, "Resultats -- analyse temporelle", c(
  "outputs/figures/01_evolution_temporelle.png",
  "outputs/figures/02_disponibilite_par_heure.png"
))

# Diapo 10 - Resultats : meteo
doc <- add_bullet_slide(doc, "Resultats -- meteo", c(
  "Association descriptive uniquement -- une correlation n'implique pas une causalite",
  sprintf("Correlation temperature / velos disponibles : %.3f (n=%d)", weather_cor$correlation_bikes_available[weather_cor$variable_meteo == "temperature"], weather_cor$n_observations[weather_cor$variable_meteo == "temperature"]),
  sprintf("Correlation precipitations / velos disponibles : %.3f (n=%d)", weather_cor$correlation_bikes_available[weather_cor$variable_meteo == "precipitation"], weather_cor$n_observations[weather_cor$variable_meteo == "precipitation"]),
  sprintf("Correlation vent / velos disponibles : %.3f (n=%d)", weather_cor$correlation_bikes_available[weather_cor$variable_meteo == "wind_speed"], weather_cor$n_observations[weather_cor$variable_meteo == "wind_speed"]),
  "Correlations proches de zero pour l'instant : la periode de collecte actuelle presente peu de variation meteo -- a reevaluer avec plus de donnees"
))

# Diapo 11 - Resultats : stations
doc <- add_bullet_slide(doc, "Resultats -- stations", c(
  sprintf("Station la plus disponible en moyenne : %s (%.1f velos en moyenne)", top_most$station_name[1], top_most$mean_bikes_available[1]),
  sprintf("Station la moins disponible en moyenne : %s (%.1f velos en moyenne)", top_least$station_name[1], top_least$mean_bikes_available[1]),
  "Plusieurs stations affichent 0 velo disponible en permanence sur la periode observee : probablement hors service -- a confirmer avec davantage d'observations",
  "Tableau complet interactif disponible dans l'onglet Stations du dashboard (recherche, tri, filtrage)"
))

# Diapo 12 - Carte
doc <- add_bullet_slide(doc, "Carte interactive (Leaflet)", c(
  "Chaque station affichee avec une couleur selon son taux d'occupation (rouge/orange/vert/bleu)",
  "Popup : nom, capacite, velos disponibles, taux d'occupation",
  "Filtres disponibles : station, statut",
  "Carte interactive -- demonstration en direct recommandee via le dashboard Shiny"
))

# Diapo 13 - Dashboard Shiny
doc <- add_bullet_slide(doc, "Dashboard Shiny", c(
  "Vue generale : KPI (stations, capacite, disponibilite, occupation) + evolution + repartition par heure",
  "Carte : stations geolocalisees avec filtres",
  "Analyse temporelle : evolution, heure, jour de semaine, heatmap jour x heure (filtres station/periode)",
  "Meteo : temperature / precipitations / vent vs disponibilite + correlations",
  "Stations : tableau interactif (DT)",
  "Methodologie : sources, periode, variables, indicateurs, limites",
  "Lancement : shiny::runApp() depuis la racine du projet"
))

# Diapo 14 - Limites
doc <- add_bullet_slide(doc, "Limites", c(
  "Periode d'etude dependante de la duree reelle de collecte (pas d'historique Velib' fourni par l'API)",
  "Certaines stations renvoient un last_reported ancien : probablement hors service",
  "Les seuils d'occupation (20% / 50% / 80%) sont des choix analytiques du projet, pas des seuils officiels",
  "Les analyses meteo ne deviendront statistiquement parlantes qu'avec plusieurs jours/semaines de collecte",
  "Une correlation observee n'est jamais presentee comme une causalite"
))

# Diapo 15 - Conclusion
doc <- add_bullet_slide(doc, "Conclusion et perspectives", c(
  "Chaine complete demontree : ingestion -> nettoyage -> transformation -> analyse -> visualisation -> dashboard Shiny",
  "Sources reelles verifiees, aucune donnee inventee",
  "Projet fonctionnel et valable sans Machine Learning",
  "Perspective (optionnelle) : un seul modele Random Forest (package ranger) pour prevoir la disponibilite a +1 heure",
  "Bonus possibles : filtrage par arrondissement, focus velos electriques, export CSV depuis le dashboard"
))

output_path <- file.path("docs", "presentation.pptx")
dir.create("docs", recursive = TRUE, showWarnings = FALSE)
print(doc, target = output_path)

cat(sprintf("Presentation generee : %s (%d diapositives)\n", output_path, length(doc)))
