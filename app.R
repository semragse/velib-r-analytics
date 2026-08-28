# Dashboard Shiny -- Velib' Analytics
#
# Prerequis : avoir execute build_dataset.R au moins une fois
# (genere data/processed/velib_weather_dataset.csv).
#
# Lancement : shiny::runApp() depuis la racine du projet.

source("R/config.R")
source("R/helpers.R")
source("R/analysis.R")

library(shiny)
library(bslib)
library(DT)
library(leaflet)
library(dplyr)
library(readr)
library(lubridate)
library(ggplot2)

# --- Chargement des donnees (une seule fois au demarrage) ---
dataset_path <- file.path(PROCESSED_DIR, "velib_weather_dataset.csv")
if (!file.exists(dataset_path)) {
  stop("Dataset introuvable : executez d'abord `Rscript build_dataset.R`.", call. = FALSE)
}

dataset <- readr::read_csv(dataset_path, show_col_types = FALSE) %>%
  dplyr::mutate(
    observed_at = lubridate::with_tz(observed_at, tzone = PROJECT_TIMEZONE),
    weekday = factor(weekday, levels = c(
      "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"
    ))
  )

# Instantane le plus recent par station, utilise pour la carte et les KPI
latest_snapshot <- dataset %>%
  dplyr::group_by(station_id) %>%
  dplyr::slice_max(observed_at, n = 1, with_ties = FALSE) %>%
  dplyr::ungroup()

station_choices <- c("Toutes les stations" = "", sort(unique(dataset$station_name)))
status_choices <- c("Tous les statuts" = "", sort(unique(dataset$station_status)))

# ==================== UI ====================

ui <- bslib::page_navbar(
  title = "Velib' Analytics",
  theme = bslib::bs_theme(version = 5, bootswatch = "flatly"),

  # --- Onglet 1 : Vue generale ---
  bslib::nav_panel(
    "Vue generale",
    bslib::layout_columns(
      bslib::value_box(title = "Nombre de stations", value = textOutput("kpi_n_stations")),
      bslib::value_box(title = "Capacite totale", value = textOutput("kpi_capacity")),
      bslib::value_box(title = "Velos disponibles (moyenne)", value = textOutput("kpi_bikes")),
      bslib::value_box(title = "Taux d'occupation moyen", value = textOutput("kpi_occupancy"))
    ),
    bslib::layout_columns(
      bslib::card(bslib::card_header("Evolution temporelle"), plotOutput("plot_overview_time")),
      bslib::card(bslib::card_header("Repartition par heure"), plotOutput("plot_overview_hour"))
    )
  ),

  # --- Onglet 2 : Carte ---
  bslib::nav_panel(
    "Carte",
    bslib::layout_sidebar(
      sidebar = bslib::sidebar(
        selectInput("map_station", "Station", choices = station_choices),
        selectInput("map_status", "Statut", choices = status_choices)
      ),
      leaflet::leafletOutput("map", height = 650)
    )
  ),

  # --- Onglet 3 : Analyse temporelle ---
  bslib::nav_panel(
    "Analyse temporelle",
    bslib::layout_sidebar(
      sidebar = bslib::sidebar(
        selectInput("time_station", "Station", choices = station_choices),
        dateRangeInput(
          "time_range", "Periode",
          start = min(dataset$observed_at, na.rm = TRUE),
          end = max(dataset$observed_at, na.rm = TRUE)
        )
      ),
      bslib::layout_columns(
        bslib::card(bslib::card_header("Evolution"), plotOutput("plot_time_evolution")),
        bslib::card(bslib::card_header("Disponibilite par heure"), plotOutput("plot_time_hour")),
        bslib::card(bslib::card_header("Par jour de semaine"), plotOutput("plot_time_weekday")),
        bslib::card(bslib::card_header("Heatmap jour x heure"), plotOutput("plot_time_heatmap"))
      )
    )
  ),

  # --- Onglet 4 : Meteo ---
  bslib::nav_panel(
    "Meteo",
    helpText(
      "Les graphiques ci-dessous montrent une association descriptive entre la meteo et la",
      "disponibilite des velos. Une correlation n'implique pas une causalite."
    ),
    bslib::layout_columns(
      bslib::card(bslib::card_header("Temperature vs disponibilite"), plotOutput("plot_weather_temp")),
      bslib::card(bslib::card_header("Precipitations vs disponibilite"), plotOutput("plot_weather_precip")),
      bslib::card(bslib::card_header("Vent vs disponibilite"), plotOutput("plot_weather_wind"))
    ),
    bslib::card(bslib::card_header("Correlations descriptives"), DT::DTOutput("table_weather_cor"))
  ),

  # --- Onglet 5 : Stations ---
  bslib::nav_panel(
    "Stations",
    DT::DTOutput("table_stations")
  ),

  # --- Onglet 6 : Methodologie ---
  bslib::nav_panel(
    "Methodologie",
    bslib::card(
      bslib::card_header("Chaine de traitement"),
      tags$p("Sources -> Ingestion -> Nettoyage -> Transformation -> Analyse -> Dashboard"),
      tags$h5("Sources"),
      tags$ul(
        tags$li("Velib' (GBFS temps reel, Smovengo) : instantane sans historique fourni ; les donnees sont collectees periodiquement (tache planifiee toutes les 15 minutes)."),
        tags$li("Meteo : Open-Meteo (source ouverte, sans cle API).")
      ),
      tags$h5("Periode couverte"),
      textOutput("meta_period"),
      tags$h5("Variables principales"),
      tags$p("station_id, station_name, latitude, longitude, capacity, bikes_available, mechanical_bikes, ebikes_available, docks_available, station_status, observed_at, temperature, precipitation, wind_speed, humidity, bike_occupancy_rate."),
      tags$h5("Indicateurs"),
      tags$p("Taux d'occupation = bikes_available / capacity. Seuils de categorisation : ",
             paste0("< ", OCCUPANCY_LOW_THRESHOLD * 100, "% (critique), "),
             paste0(OCCUPANCY_LOW_THRESHOLD * 100, "-", OCCUPANCY_MID_THRESHOLD * 100, "% (faible), "),
             paste0(OCCUPANCY_MID_THRESHOLD * 100, "-", OCCUPANCY_HIGH_THRESHOLD * 100, "% (normale), "),
             paste0("> ", OCCUPANCY_HIGH_THRESHOLD * 100, "% (elevee). Ces seuils sont des choix analytiques du projet, pas des seuils officiels.")),
      tags$h5("Limites"),
      tags$ul(
        tags$li("La periode d'etude depend de la duree reelle de collecte."),
        tags$li("Certaines stations renvoient un last_reported ancien (station probablement hors service)."),
        tags$li("Les analyses meteo ne deviennent statistiquement parlantes qu'avec plusieurs jours de collecte.")
      )
    )
  )
)

# ==================== SERVEUR ====================

server <- function(input, output, session) {

  # ---------- Vue generale ----------
  output$kpi_n_stations <- renderText(as.character(dplyr::n_distinct(dataset$station_id)))
  output$kpi_capacity <- renderText(as.character(sum(latest_snapshot$capacity, na.rm = TRUE)))
  output$kpi_bikes <- renderText(sprintf("%.1f", mean(dataset$bikes_available, na.rm = TRUE)))
  output$kpi_occupancy <- renderText(sprintf("%.1f %%", mean(dataset$bike_occupancy_rate, na.rm = TRUE) * 100))

  output$plot_overview_time <- renderPlot({
    ts <- summarize_time_series(dataset)
    ggplot2::ggplot(ts, ggplot2::aes(x = observed_at, y = mean_bikes_available)) +
      ggplot2::geom_line(color = "steelblue") +
      ggplot2::labs(x = "Date/heure", y = "Velos disponibles (moyenne)") +
      ggplot2::theme_minimal()
  })

  output$plot_overview_hour <- renderPlot({
    bh <- summarize_by_hour(dataset)
    ggplot2::ggplot(bh, ggplot2::aes(x = hour, y = mean_bikes_available)) +
      ggplot2::geom_col(fill = "steelblue") +
      ggplot2::labs(x = "Heure", y = "Velos disponibles (moyenne)") +
      ggplot2::theme_minimal()
  })

  # ---------- Carte ----------
  output$map <- leaflet::renderLeaflet({
    map_data <- latest_snapshot
    if (nzchar(input$map_station)) {
      map_data <- dplyr::filter(map_data, station_name == input$map_station)
    }
    if (nzchar(input$map_status)) {
      map_data <- dplyr::filter(map_data, station_status == input$map_status)
    }

    map_data <- map_data %>%
      dplyr::mutate(
        popup = sprintf(
          "<b>%s</b><br>Capacite : %s<br>Velos disponibles : %s<br>Occupation : %s %%",
          station_name, capacity, bikes_available,
          ifelse(is.na(bike_occupancy_rate), "NA", sprintf("%.1f", bike_occupancy_rate * 100))
        ),
        color = occupancy_color(bike_occupancy_rate)
      )

    leaflet::leaflet(map_data) %>%
      leaflet::addTiles() %>%
      leaflet::addCircleMarkers(
        lng = ~longitude, lat = ~latitude,
        color = ~color, radius = 6, stroke = FALSE, fillOpacity = 0.8,
        popup = ~popup
      ) %>%
      leaflet::addLegend(
        position = "bottomright",
        colors = c("red", "orange", "green", "blue"),
        labels = c(
          sprintf("< %d %% (critique)", OCCUPANCY_LOW_THRESHOLD * 100),
          sprintf("%d-%d %% (faible)", OCCUPANCY_LOW_THRESHOLD * 100, OCCUPANCY_MID_THRESHOLD * 100),
          sprintf("%d-%d %% (normale)", OCCUPANCY_MID_THRESHOLD * 100, OCCUPANCY_HIGH_THRESHOLD * 100),
          sprintf("> %d %% (elevee)", OCCUPANCY_HIGH_THRESHOLD * 100)
        ),
        title = "Taux d'occupation"
      )
  })

  # ---------- Analyse temporelle ----------
  time_filtered <- reactive({
    d <- dataset %>%
      dplyr::filter(
        as.Date(observed_at) >= input$time_range[1],
        as.Date(observed_at) <= input$time_range[2]
      )
    if (nzchar(input$time_station)) {
      d <- dplyr::filter(d, station_name == input$time_station)
    }
    d
  })

  output$plot_time_evolution <- renderPlot({
    ts <- summarize_time_series(time_filtered())
    ggplot2::ggplot(ts, ggplot2::aes(x = observed_at, y = mean_bikes_available)) +
      ggplot2::geom_line(color = "steelblue") +
      ggplot2::labs(x = "Date/heure", y = "Velos disponibles (moyenne)") +
      ggplot2::theme_minimal()
  })

  output$plot_time_hour <- renderPlot({
    bh <- summarize_by_hour(time_filtered())
    ggplot2::ggplot(bh, ggplot2::aes(x = hour, y = mean_bikes_available)) +
      ggplot2::geom_col(fill = "steelblue") +
      ggplot2::labs(x = "Heure", y = "Velos disponibles (moyenne)") +
      ggplot2::theme_minimal()
  })

  output$plot_time_weekday <- renderPlot({
    ggplot2::ggplot(time_filtered(), ggplot2::aes(x = weekday, y = bike_occupancy_rate)) +
      ggplot2::geom_boxplot(fill = "lightblue") +
      ggplot2::labs(x = NULL, y = "Taux d'occupation") +
      ggplot2::theme_minimal() +
      ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 30, hjust = 1))
  })

  output$plot_time_heatmap <- renderPlot({
    heat_data <- time_filtered() %>%
      dplyr::group_by(weekday, hour) %>%
      dplyr::summarise(mean_occupancy_rate = mean(bike_occupancy_rate, na.rm = TRUE), .groups = "drop")
    ggplot2::ggplot(heat_data, ggplot2::aes(x = hour, y = weekday, fill = mean_occupancy_rate)) +
      ggplot2::geom_tile() +
      ggplot2::scale_fill_viridis_c(na.value = "grey90") +
      ggplot2::labs(x = "Heure", y = NULL, fill = "Occupation") +
      ggplot2::theme_minimal()
  })

  # ---------- Meteo ----------
  output$plot_weather_temp <- renderPlot({
    ggplot2::ggplot(dataset, ggplot2::aes(x = temperature, y = bikes_available)) +
      ggplot2::geom_point(alpha = 0.3, color = "tomato") +
      ggplot2::geom_smooth(method = "lm", se = FALSE, color = "black") +
      ggplot2::labs(x = "Temperature (C)", y = "Velos disponibles") +
      ggplot2::theme_minimal()
  })

  output$plot_weather_precip <- renderPlot({
    ggplot2::ggplot(dataset, ggplot2::aes(x = precipitation, y = bikes_available)) +
      ggplot2::geom_point(alpha = 0.3, color = "steelblue") +
      ggplot2::geom_smooth(method = "lm", se = FALSE, color = "black") +
      ggplot2::labs(x = "Precipitations (mm)", y = "Velos disponibles") +
      ggplot2::theme_minimal()
  })

  output$plot_weather_wind <- renderPlot({
    ggplot2::ggplot(dataset, ggplot2::aes(x = wind_speed, y = bikes_available)) +
      ggplot2::geom_point(alpha = 0.3, color = "darkgreen") +
      ggplot2::geom_smooth(method = "lm", se = FALSE, color = "black") +
      ggplot2::labs(x = "Vitesse du vent (km/h)", y = "Velos disponibles") +
      ggplot2::theme_minimal()
  })

  output$table_weather_cor <- DT::renderDT({
    DT::datatable(weather_correlation(dataset), options = list(dom = "t"), rownames = FALSE) %>%
      DT::formatRound(columns = "correlation_bikes_available", digits = 3)
  })

  # ---------- Stations ----------
  output$table_stations <- DT::renderDT({
    DT::datatable(summarize_stations(dataset), options = list(pageLength = 15), rownames = FALSE) %>%
      DT::formatRound(columns = c("mean_bikes_available", "mean_occupancy_rate", "pct_low_occupancy", "pct_high_occupancy"), digits = 2)
  })

  # ---------- Methodologie ----------
  output$meta_period <- renderText({
    sprintf(
      "Du %s au %s (%d observations, %d stations).",
      format(min(dataset$observed_at, na.rm = TRUE)),
      format(max(dataset$observed_at, na.rm = TRUE)),
      nrow(dataset), dplyr::n_distinct(dataset$station_id)
    )
  })
}

shinyApp(ui, server)
