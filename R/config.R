# Configuration centrale du projet
# Toutes les URLs ci-dessous ont ete verifiees manuellement (reponses reelles).

# --- Sources Velib' (GBFS temps reel, Smovengo) ---
VELIB_STATION_INFO_URL   <- "https://velib-metropole-opendata.smovengo.cloud/opendata/Velib_Metropole/station_information.json"
VELIB_STATION_STATUS_URL <- "https://velib-metropole-opendata.smovengo.cloud/opendata/Velib_Metropole/station_status.json"

# --- Source meteo (Open-Meteo, sans cle API) ---
WEATHER_LATITUDE   <- 48.8566
WEATHER_LONGITUDE  <- 2.3522
WEATHER_FORECAST_URL <- "https://api.open-meteo.com/v1/forecast"
WEATHER_ARCHIVE_URL  <- "https://archive-api.open-meteo.com/v1/archive"
WEATHER_HOURLY_VARS <- c("temperature_2m", "precipitation", "wind_speed_10m", "relative_humidity_2m")

# --- Fuseau horaire du projet ---
PROJECT_TIMEZONE <- "Europe/Paris"

# --- Chemins de stockage ---
RAW_VELIB_DIR   <- file.path("data", "raw", "velib")
RAW_WEATHER_DIR <- file.path("data", "raw", "weather")
PROCESSED_DIR   <- file.path("data", "processed")

# --- Seuils analytiques (choix du projet, pas des seuils officiels) ---
OCCUPANCY_LOW_THRESHOLD  <- 0.20 # en dessous : station consideree "presque vide"
OCCUPANCY_HIGH_THRESHOLD <- 0.80 # au-dessus : station consideree "fortement occupee"
OCCUPANCY_MID_THRESHOLD  <- 0.50 # separation supplementaire pour la couleur de la carte
