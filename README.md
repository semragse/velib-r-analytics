# Vélib' Analytics — TP Programmation en langage R

Analyse de la mobilité urbaine à vélo à Paris à partir des données Vélib' et météorologiques.

TP de module (Master 2 Big Data & IA) — pas un mémoire de recherche.

## Sources de données (vérifiées, réelles)

- **Vélib' (GBFS temps réel, Smovengo)**
  - `https://velib-metropole-opendata.smovengo.cloud/opendata/Velib_Metropole/station_information.json`
  - `https://velib-metropole-opendata.smovengo.cloud/opendata/Velib_Metropole/station_status.json`
  - ⚠️ Ce flux est un **instantané temps réel**, sans historique. Le dataset temporel est
    constitué en interrogeant ce flux périodiquement (voir plus bas).
- **Météo — Open-Meteo** (source ouverte, sans clé API)
  - `https://api.open-meteo.com/v1/forecast` (temps réel / court historique via `past_days`)
  - `https://archive-api.open-meteo.com/v1/archive` (historique lointain)

## Prérequis

- **R** (≥ 4.x) : https://cran.r-project.org/bin/windows/base/
- Packages : `httr2`, `jsonlite`, `dplyr`, `tidyr`, `purrr`, `readr`, `lubridate`, `stringr`,
  `ggplot2`, `scales`, `sf`, `leaflet`, `shiny`, `bslib`, `DT`, `testthat`, `officer` (présentation)

Installation des packages :

```r
install.packages(c(
  "httr2", "jsonlite", "dplyr", "tidyr", "purrr", "readr", "lubridate",
  "stringr", "ggplot2", "scales", "sf", "leaflet", "shiny", "bslib", "DT",
  "testthat", "officer"
))
```

## Collecte des données

Comme l'API Vélib' ne fournit pas d'historique, ce projet collecte des instantanés au fil
du temps via `collect_snapshot.R`, à exécuter périodiquement (ex : toutes les 15 minutes).

Test manuel (une seule collecte) :

```powershell
cd velib-r-project
Rscript collect_snapshot.R
```

Chaque exécution :
- ajoute une ligne par station Vélib' dans `data/raw/velib/velib_AAAA-MM-JJ.csv` ;
- met à jour les données météo horaires du jour dans `data/raw/weather/weather_AAAA-MM-JJ.csv`.

### Collecte automatique (tâche planifiée Windows)

Une tâche planifiée `VelibCollectSnapshot` exécute `run_collect.bat` (qui appelle `collect_snapshot.R`)
toutes les 15 minutes. Pour la recréer sur une autre machine :

```powershell
$projectDir = (Get-Location).Path
$action = New-ScheduledTaskAction -Execute "$projectDir\run_collect.bat" -WorkingDirectory $projectDir
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 15) -RepetitionDuration (New-TimeSpan -Days 3650)
Register-ScheduledTask -TaskName "VelibCollectSnapshot" -Action $action -Trigger $trigger
```

Les logs sont écrits dans `logs/collect.log`.

## Dashboard Shiny

```powershell
Rscript -e "shiny::runApp()"
```

Nécessite d'avoir exécuté `build_dataset.R` au préalable. Onglets : Vue générale, Carte,
Analyse temporelle, Météo, Stations, Méthodologie.

## Tests

```powershell
Rscript tests/run_tests.R
```

Couvre : calcul du taux d'occupation (dont division par zéro), conversion des fuseaux horaires,
détection des valeurs négatives/incohérentes, colonnes attendues du dataset final.

## Présentation

```powershell
Rscript generate_presentation.R
```

Génère `docs/presentation.pptx` (15 diapositives) à partir des données et graphiques déjà produits.

## Structure du projet

```text
velib-r-project/
├── README.md
├── app.R                    # dashboard Shiny (6 onglets)
├── collect_snapshot.R       # collecte périodique Vélib' + météo
├── build_dataset.R          # nettoyage + fusion + variables dérivées
├── run_analysis.R           # analyses + graphiques ggplot2
├── generate_presentation.R  # génère docs/presentation.pptx
├── run_collect.bat          # appelé par la tâche planifiée Windows
├── R/
│   ├── config.R             # URLs, seuils, chemins
│   ├── helpers.R            # utilitaires partagés
│   ├── ingestion_velib.R    # ingestion Vélib'
│   ├── ingestion_weather.R  # ingestion météo
│   ├── cleaning.R           # nettoyage, contrôle qualité
│   ├── transformation.R     # variables dérivées, fusion
│   └── analysis.R           # statistiques et indicateurs
├── data/
│   ├── raw/                 # données brutes collectées (non versionnées)
│   └── processed/           # dataset analytique nettoyé
├── outputs/
│   ├── figures/              # graphiques ggplot2 (PNG)
│   └── tables/                # tableaux résumés (CSV)
├── docs/
│   ├── data_dictionary.md
│   └── presentation.pptx    # généré, non versionné
└── tests/
    ├── run_tests.R
    └── testthat/
```

## Avancement

- [x] Ingestion Vélib' + météo, collecte automatique (tâche planifiée toutes les 15 min)
- [x] Nettoyage, contrôle qualité, fusion Vélib'/météo, variables dérivées
- [x] Analyses exploratoires (temporel, météo, stations) + graphiques ggplot2
- [x] Carte Leaflet (onglet du dashboard)
- [x] Dashboard Shiny (testé, fonctionnel)
- [x] Tests (`tests/run_tests.R`)
- [x] Documentation (`docs/data_dictionary.md`, présentation PowerPoint)
- [ ] Machine Learning (optionnel, non réalisé)

Construire le dataset analytique (après avoir laissé `collect_snapshot.R` accumuler des données) :

```powershell
Rscript build_dataset.R
```

Ce script charge `data/raw/`, nettoie, mesure la qualité des données, fusionne avec la météo,
ajoute les variables calendaires et le taux d'occupation, puis écrit
`data/processed/velib_weather_dataset.csv`.

Lancer les analyses exploratoires (après `build_dataset.R`) :

```powershell
Rscript run_analysis.R
```

Produit des tableaux dans `outputs/tables/` (CSV) et des graphiques dans `outputs/figures/` (PNG) :
évolution temporelle, disponibilité par heure, semaine vs week-end, occupation par jour,
relation avec la météo (température/pluie/vent), classement des stations.

## Limites connues

- La période d'étude dépend de la durée réelle de collecte (pas d'historique Vélib' fourni par l'API).
- Les seuils d'occupation (20 % / 80 %) sont des choix analytiques du projet, pas des seuils officiels.
- Certaines stations renvoient un `last_reported` ancien (parfois plusieurs années) : elles semblent hors
  service ou n'ont pas été mises à jour récemment par l'opérateur. Ces observations sont conservées mais
  peuvent fausser les analyses temporelles si elles ne sont pas filtrées sur `station_status == "OPEN"`.
- 9 observations mesurées avec `bikes_available > capacity` (incohérence source, non corrigée, flag
  `is_within_capacity` disponible pour filtrage).
- Les analyses météo (température/pluie/vent) ne seront statistiquement parlantes qu'une fois la
  collecte étalée sur plusieurs jours à semaines (actuellement peu de variation météo observée).
