# # install.packages("httr") if needed
# library(httr)
#
# res <- POST(
#   url = "http://localhost:8000/trigger-validation",
#   body = list(payload = "test from R"),
#   encode = "json"
# )
#
# # Print response
# content(res)
#
#
#
# library(httr)
#
# # Send payload to the Plumber API
# res <- POST(
#   url = "http://localhost:8000/trigger-validation",
#   body = list(payload = "test from R"),
#   encode = "json"
# )
#
# # Print status and message from the API response
# status_code(res)  # Print the HTTP status code (e.g., 200)
# content(res)      # Print the API's response content
