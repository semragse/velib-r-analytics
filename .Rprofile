# Ce reseau necessite wininet (libcurl echoue en SSL derriere le proxy local)
options(download.file.method = "wininet", repos = c(CRAN = "https://cloud.r-project.org"))

# Fixe la librairie utilisateur explicitement : R_LIBS_USER n'est pas toujours
# herite par les nouveaux processus (terminaux VS Code ouverts avant la mise a jour du PATH).
user_lib <- "C:/Users/sgarmes/Documents/R/win-library/4.6"
if (dir.exists(user_lib) && !(user_lib %in% .libPaths())) {
  .libPaths(c(user_lib, .libPaths()))
}
