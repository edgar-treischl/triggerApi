#' Run the Trigger API
#'
#' This function launches the REST API defined in `inst/api/plumber.R`.
#'
#' @param host Hostname to bind to (default: "0.0.0.0")
#' @param port Port to run the API on (default: 8000)
#' @param swagger Show Swagger UI docs (default: TRUE)
#' @param debug Enable Plumber debug mode (default: FALSE)
#' @export
run_api <- function(host = "0.0.0.0", port = 8000) {
  callr::r_bg(function() {
    pr <- plumber::plumb(system.file("api", "plumber.R", package = "trigger"))
    plumber::pr_set_debug(pr, FALSE)
    pr$run(host = host, port = port)
  })
}

# run_api <- function() {
#   # Load your plumber router from file
#   #source(here::here("trigger.R"))
#   pr <- plumber::plumb(system.file("api", "plumber.R", package = "trigger"))
#
#   plumber::pr_set_debug(pr, debug = FALSE)
#
#   # Set Swagger UI docs (Plumber does this automatically, but you can override or customize)
#   #pr$setDocs("swagger")
#
#   # Run API
#   pr$run(host = "0.0.0.0", port = 8000)
#
# }




