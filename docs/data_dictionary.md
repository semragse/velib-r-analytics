# Dictionnaire de données — Vélib' Analytics

Colonnes du dataset analytique (`data/processed/velib_weather_dataset.csv`),
produit par `build_dataset.R`.

## Vélib' (source : GBFS Smovengo)

| Variable | Type | Description |
|---|---|---|
| `station_id` | character | Identifiant unique de la station (GBFS) |
| `station_code` | character | Code de station utilisé pour la jointure information/statut |
| `station_name` | character | Nom de la station |
| `latitude` | numeric | Latitude |
| `longitude` | numeric | Longitude |
| `capacity` | numeric | Capacité totale de la station (bornes) |
| `bikes_available` | numeric | Nombre de vélos disponibles (total) |
| `mechanical_bikes` | numeric | Nombre de vélos mécaniques disponibles |
| `ebikes_available` | numeric | Nombre de vélos électriques disponibles |
| `docks_available` | numeric | Nombre de places disponibles |
| `station_status` | character | `OPEN`, `CLOSED` ou `UNKNOWN`, dérivé de `is_installed`/`is_renting`/`is_returning` |
| `observed_at` | datetime | Horodatage de l'observation (fuseau Europe/Paris), issu de `last_reported` |
| `ingested_at` | datetime | Horodatage de la collecte par notre script |
| `is_valid_capacity` | logical | `capacity` non manquante et ≥ 0 |
| `is_valid_bikes` | logical | `bikes_available` non manquant et ≥ 0 |
| `is_valid_docks` | logical | `docks_available` non manquant et ≥ 0 |
| `is_valid_coords` | logical | Coordonnées présentes et dans les bornes valides |
| `is_within_capacity` | logical | `bikes_available` ≤ `capacity` (ou l'une des deux valeurs est manquante) |

## Météo (source : Open-Meteo)

| Variable | Type | Description |
|---|---|---|
| `weather_join_time` | datetime | Heure (arrondie) utilisée pour la jointure avec Vélib' |
| `temperature` | numeric | Température (°C) |
| `precipitation` | numeric | Précipitations (mm) |
| `wind_speed` | numeric | Vitesse du vent (km/h) |
| `humidity` | numeric | Humidité relative (%) |

## Variables calendaires dérivées

| Variable | Type | Description |
|---|---|---|
| `year` | numeric | Année |
| `month` | numeric | Mois (1-12) |
| `week` | numeric | Semaine ISO |
| `day` | numeric | Jour du mois |
| `weekday` | character (facteur) | Jour de la semaine (Monday...Sunday) |
| `hour` | numeric | Heure (0-23) |
| `is_weekend` | logical | `TRUE` si samedi ou dimanche |

## Indicateur analytique

| Variable | Type | Description |
|---|---|---|
| `bike_occupancy_rate` | numeric | `bikes_available / capacity`, `NA` si `capacity` est manquante ou nulle (évite la division par zéro) |

## Seuils analytiques (configurables dans `R/config.R`)

Ces seuils sont des **choix du projet**, pas des seuils officiels de Vélib' Métropole :

| Seuil | Valeur par défaut | Usage |
|---|---|---|
| `OCCUPANCY_LOW_THRESHOLD` | 0.20 | En dessous : station considérée "presque vide" |
| `OCCUPANCY_MID_THRESHOLD` | 0.50 | Séparation intermédiaire pour la couleur de la carte |
| `OCCUPANCY_HIGH_THRESHOLD` | 0.80 | Au-dessus : station considérée "fortement occupée" |

## Limites connues

- Le flux Vélib' (GBFS) ne fournit pas d'historique : la profondeur temporelle du dataset dépend
  uniquement de la durée de collecte via `collect_snapshot.R`.
- Certaines stations renvoient un `observed_at` (dérivé de `last_reported`) très ancien : elles
  semblent hors service depuis longtemps côté opérateur.
- Une association statistique entre météo et disponibilité (colonnes météo ci-dessus) n'implique
  pas une causalité.
