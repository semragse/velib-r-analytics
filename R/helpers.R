# Fonctions utilitaires partagees entre les modules

# Retourne y si x est NULL, sinon x (evite les erreurs sur champs JSON optionnels)
`%||%` <- function(x, y) if (is.null(x)) y else x

# Couleur de station pour la carte, selon les categories du cahier des charges (section 31)
occupancy_color <- function(rate) {
  dplyr::case_when(
    is.na(rate) ~ "gray",
    rate < OCCUPANCY_LOW_THRESHOLD ~ "red",
    rate < OCCUPANCY_MID_THRESHOLD ~ "orange",
    rate < OCCUPANCY_HIGH_THRESHOLD ~ "green",
    TRUE ~ "blue"
  )
}
