#* @apiTitle Trigger API
#* @apiDescription Validate tables using Pointblank
#* @apiVersion 1.0.0
#*

#* Ping endpoint for health checks
#* @post /ping
#* @response 200 OK
function(req, res) {
  list(status = "ok")
}



#  Filter ########
#* API Filter
#* @filter check_api_key
function(req, res) {
  # Define public paths that do not require authentication: "/trigger" for dev
  public_paths <- c("/ping", "/__docs__", "/openapi.json")

  # Log the request path for debugging
  cat("Request Path:", req$PATH_INFO, "\n")

  # Bypass API key validation for public paths
  # if (req$PATH_INFO %in% public_paths) {
  #   return(plumber::forward())  # Pass the request without API key validation
  # }

  if (grepl("^/(__docs|openapi\\.json|ping)", req$PATH_INFO)) {
    return(plumber::forward())
  }

  # if (req$PATH_INFO == "/send_error_mail") {
  #   return(plumber::forward())
  # }

  # if (req$PATH_INFO == "/trigger") {
  #   return(plumber::forward())
  # }

  # Read token
  auth_header <- req$HTTP_AUTHORIZATION
  cat("Header:", auth_header, "\n")

  # Check if the header is missing
  if (is.null(auth_header) || !grepl("^Bearer ", auth_header)) {
    res$status <- 401
    return(list(
      status = "error",
      message = "Missing or invalid Authorization header. Use 'Authorization: Bearer <token>'."
    ))
  }

  # Extract the token
  token <- sub("^Bearer\\s+", "", auth_header)
  cat("token:", token, "\n")


  # Connect to GitLab API to validate the token and get user info
  gitlab_url <- "https://gitlab.lrz.de"

  user_info <- tryCatch({
    myuser <- get_UserInfo(token = token)
  }, error = function(e) {
    res$status <- 401
    return(list(
      status = "error",
      message = "Invalid GitLab token or unauthorized.",
      details = e$message
    ))
  })

  # Store token and user info in the request for use in endpoints
  req$gitlab_token <- token
  req$gitlab_user <- myuser$user
  req$name <- myuser$name
  req$mail <- myuser$mail

  print(myuser)

  # Allow request to proceed
  plumber::forward()

}





#  trigger ########
#* Trigger Validation
#* @post /trigger
#* @param table The name of the table to validate. Must be a non-empty string.
#* @response 200 Returns validation started response
#* @response 400 If the table name is missing or invalid
function(req, res, table) {
  # Check if the table parameter is provided

  token <- req$gitlab_token


  #Get allowed tables
  df <- sp3ctr::get_pipes(token = token)
  allowed_tables <- df$table

  # Validate input
  if (!(table %in% allowed_tables)) {
    res$status <- 400
    return(list(
      status = "error",
      message = glue::glue("Table '{table}' is not allowed."),
      allowed_tables = allowed_tables
    ))
  }

  # Set Git user info based on token
  system(paste("git config user.name", shQuote(req$name)))
  system(paste("git config user.email", shQuote(req$mail)))

  # Run the validation pipe
  # sp3ctr::create_intel(table = table,
  #                      token = token,
  #                      git_username = req$name)


  # Start background process
  callr::r_bg(function(table, token, git_username) {
    tryCatch({
      #sp3ctr::simulate_bg_error()
      sp3ctr::create_intel(table = table, token = token, git_username = git_username)
    }, error = function(e) {
      # Send an error email if the process fails
      #sp3ctr::send_errormail(table = table, e$message)
    })
  }, args = list(table = table, token = token, git_username = req$name))

  # Return immediately
  return(list(status = "Creating your intel in the background. You will be informed if the pipe breaks."))

}


#  Mail ########
#* Send error email notification
#* @post /send_error_mail
#* @param table The name of the table where the error happened
#* @param message The error message to send
#* @response 200 Returns success status
#* @response 500 Returns error status and message
function(req, res) {
  tryCatch({
    message("Last update ..")
    message("Parsing JSON body...")
    info <- jsonlite::fromJSON(req$postBody)

    message("Extracting table and message...")
    table <- info$table
    message_text <- info$message  # Avoid overwriting `message()` base function

    message("Sending email...")
    sp3ctr::send_errormail(message = message_text, table = table)

    res$status <- 200
    list(status = "email_sent")

  }, error = function(e) {
    res$status <- 500
    list(status = "error", message = conditionMessage(e))
  })
}


#  testpipe ########
#* Test A Validation Pipe
#* @post /testpipe
#* @param table The name of the table to validate.
#* @response 200 Returns if test_pipe returned an error or not
#* @response 400 If the table name is missing or invalid
function(req, res, table) {
  token <- req$gitlab_token

  # Define allowed tables
  #allowed_tables <- c("penguins")
  df <- sp3ctr::get_pipes(token = token)
  allowed_tables <- df$table

  # Check if the requested table is allowed
  if (!(table %in% allowed_tables)) {
    res$status <- 400  # Set HTTP 400 Bad Request
    return(list(
      status = "error",
      message = glue::glue("Table '{table}' is not allowed."),
      allowed_tables = allowed_tables
    ))
  }

  tryCatch({
    data <- palmerpenguins::penguins_raw

    agent_validated <- sp3ctr::get_validationpipe(table_name = table,
                                                  type = "raw",
                                                  data = data,
                                                  interrogate = TRUE)
    # Check if all validation checks passed
    agent_validated_list <- pointblank::get_agent_x_list(agent_validated)
    all_passed <- all(agent_validated_list$f_failed == 0)

    validation_results <- agent_validated$validation_set

    failed_tests <- validation_results |>
      dplyr::filter(f_failed > 0) |>
      dplyr::mutate(
        column = sapply(column, function(x) paste(x, collapse = ","))
      ) |>
      dplyr::select(i, assertion_type, column, f_failed, brief)

    list(
      status = "OK",
      table = table,
      all_tests_succeded = all_passed,
      failed_tests = failed_tests
    )
  }, error = function(e) {
    res$status <- 500
    list(
      status = "error",
      message = glue::glue("Validation failed for table '{table}': {e$message}")
    )
  })
}
