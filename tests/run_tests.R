# Execute tous les tests du projet
# Usage : Rscript tests/run_tests.R (depuis la racine du projet)

library(testthat)

test_dir("tests/testthat", reporter = "summary")
