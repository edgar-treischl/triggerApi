library(testthat)

test_that("Trigger endpoint /test returns results", {

  r <- callr::r_bg(function() {
    pr <- plumber::plumb(system.file("api", "plumber.R", package = "trigger"))
    pr$run(host = "127.0.0.1", port = 8000)
  })

  # Give the API time to start
  Sys.sleep(1.5)

  res <- httr::POST(
    url = "http://127.0.0.1:8000/ping",
    body = list(table = "penguins"),
    encode = "form"
  )

  expect_equal(httr::status_code(res), 200)
  expect_equal(httr::headers(res)$`content-type`, "application/json")

  r$kill()
})



