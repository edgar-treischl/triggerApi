library(trigger)
#pr <- plumber::plumb(system.file("api", "plumber.R", package = "trigger"))
pr <- plumber::plumb(here::here("inst", "api", "plumber.R"))

# plumber::pr_set_debug: Set debug mode for the Plumber API
plumber::pr_set_debug(pr, debug = TRUE)

# Set Swagger UI docs (Plumber does this automatically, but you can override or customize)
#pr$setDocs("swagger")

#pr$setDocs("swagger", swaggerPath = "/__docs__/", openapiPath = "/openapi.json")


# Run API
pr$run(host = "0.0.0.0", port = 8000)
