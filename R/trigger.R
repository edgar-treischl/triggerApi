#' Browse GitLab Function
#'
#' This function opens the specified GitLab URL in the default web browser.
#'
#' @export
#'
browse_gitlab <- function() {
  url <- 'https://gitlab.lrz.de/edgar-treischl/trigger'
  utils::browseURL(url)
}

#' Get Hash of a Table Data and Schema
#'
#' @param table_name Table name
#' @param schema Schema name
#' @param hash_file Path to the hash file (YAML format)
#'
#' @returns A list
#' @export
#'
get_hash <- function(table_name,
                     schema = "public",
                     hash_file = "my_table_hashes.yml") {

  #con <- AmtSchulPG::DB_connect()
  # Get the database credentials
  get <- config::get(file = here::here("config.yml"))
  db <- get$db
  db_host <- get$db_host
  db_port <- get$db_port
  db_user <- get$db_user
  db_password <- get$db_password
  #db_mode <- get$db_mode

  # Connect to the database
  con <- DBI::dbConnect(RPostgres::Postgres(),
                        dbname = db,
                        host = db_host,
                        port = db_port,
                        user = db_user,
                        password = db_password)

  # Check if connection is valid
  if (!DBI::dbIsValid(con)) {
    cli::cli_abort("Failed to connect to the database. Please check your credentials and network.")
  }

  # -- 1. Get and hash schema info
  schema_query <- sprintf("
    SELECT column_name, data_type, is_nullable, ordinal_position
    FROM information_schema.columns
    WHERE table_schema = '%s' AND table_name = '%s'
    ORDER BY ordinal_position", schema, table_name)

  schema_df <- DBI::dbGetQuery(con, schema_query)
  hash_schema <- digest::digest(schema_df, algo = "sha256")

  # -- 2. Get and hash data content
  data_query <- sprintf(
    "SELECT md5(string_agg(md5(t::text), '')) AS checksum
     FROM (SELECT * FROM %s.%s ORDER BY 1) t",
    schema, table_name
  )
  hash_data <- DBI::dbGetQuery(con, data_query)$checksum

  #AmtSchulPG::DB_disconnect(con)
  on.exit(DBI::dbDisconnect(con), add = TRUE)

  # -- 3. Compose current hash list
  current_hashes <- list(
    hash_schema = hash_schema,
    hash_data = hash_data
  )

  # -- 4. First-time write if file does not exist
  if (!file.exists(hash_file)) {
    cli::cli_alert_warning("No previous hash file found. Creating a new one.")
    yaml::write_yaml(current_hashes, hash_file)
    return(invisible(current_hashes))
  }

  # -- 5. Load previous hashes from file
  previous_hashes <- yaml::read_yaml(hash_file)

  # -- 6. Compare using correct keys
  schema_changed <- !identical(previous_hashes$hash_schema, current_hashes$hash_schema)
  data_changed   <- !identical(previous_hashes$hash_data, current_hashes$hash_data)

  # -- 7. CLI output
  if (schema_changed) {
    cli::cli_alert_danger("Schema hash has changed for table {.strong {table_name}}.")
  } else {
    cli::cli_alert_success("Schema hash unchanged.")
  }

  if (data_changed) {
    cli::cli_alert_danger("Data hash has changed for table {.strong {table_name}}.")
  } else {
    cli::cli_alert_success("Data hash unchanged.")
  }

  # Update the file if changes are detected
  if (schema_changed || data_changed) {
    cli::cli_alert_info("Updating hash file with new values.")
    yaml::write_yaml(current_hashes, hash_file)
  } else {
    cli::cli_alert_info("Hash file remains unchanged.")
  }

  # Return result invisibly
  invisible(list(
    current = current_hashes,
    previous = previous_hashes,
    schema_changed = schema_changed,
    data_changed = data_changed
  ))
}


# hash_schema <- get_hash(table_name = "test")
# hash_schema


#' Send a Test Mail
#'
#' @param name Name of the recipient (default is "Edgar").
#'
#' @description This function sends a test email with a plot attached as a PDF.
#' @export

send_TestMail <- function(name = "Edgar") {
  # Create plot data
  variety <- rep(LETTERS[1:7], each = 40)
  treatment <- rep(c("high", "low"), each = 20)
  note <- seq(1:280) + sample(1:150, 280, replace = TRUE)
  data <- data.frame(variety, treatment, note)

  # Create a plot
  gg <- ggplot2::ggplot(data, ggplot2::aes(x = variety, y = note, fill = treatment)) +
    ggplot2::geom_boxplot()

  # Save the plot as a PDF
  pdf_file <- tempfile(fileext = ".pdf")
  ggplot2::ggsave(pdf_file, plot = gg)

  # Generate the body text
  body_text <- paste(
    "Hello", name, "\n\n",
    "This is a test mail to see if the PDF with the plot is attached correctly.\n\n",
    "Please find the plot in the attachment.\n\n",
    "Cheerio,\n",
    "Edgar"
  )

  body_text_md <- blastula::md(body_text)

  # Compose the email
  email <- blastula::compose_email(body = body_text)

  # Attach the PDF file
  email <- email |>
    blastula::add_attachment(file = pdf_file)

  # Get email sender and recipient details from config
  report_from <- config::get("report_from")
  report_to <- config::get("report_to")

  #Send the email
  email |>
    blastula::smtp_send(
      to = report_to,
      from = report_from,
      subject = "Testrun with Plot",
      credentials = blastula::creds_file(file = "my_mail_creds")
    )

  # Clean up
  unlink(pdf_file)
}

#TestMail()




#' Get User Infos from GitLab
#'
#' @param token GitLab API token
#'
#' @returns A list containing user information such as username, name, and email.
#' @export
#'
get_UserInfo <- function(token) {
  base_url <- "https://gitlab.lrz.de/api/v4"


  # Request user info
  res <- httr::GET(
    url = paste0(base_url, "/user"),
    httr::add_headers(Authorization = paste("Bearer", token))
  )

  httr::stop_for_status(res)

  # Parse response
  my_user <- jsonlite::fromJSON(httr::content(res, "text"))

  mylist <- list(user = my_user$username, name = my_user$name, mail = my_user$email)
  mylist
}

# myuser <- get_userinfo(token = Sys.getenv("GITLAB_API_TOKEN"))
#
# user <- myuser$user
# name <- myuser$name
# mail <- myuser$mail

#' Create API Documentation from Plumber File
#'
#' @returns A list containing the API documentation with title, description, version, and endpoints.
#' @export
#'
create_ApiDoc <- function() {
  # Step 1: Read the plumber file
  lines <- readLines(system.file("api", "plumber.R", package = "trigger"))

  # Step 2: Extract API metadata
  api_title <- sub("^#\\*\\s*@apiTitle\\s*", "", grep("^#\\*\\s*@apiTitle", lines, value = TRUE))
  api_description <- sub("^#\\*\\s*@apiDescription\\s*", "", grep("^#\\*\\s*@apiDescription", lines, value = TRUE))
  api_version <- sub("^#\\*\\s*@apiVersion\\s*", "", grep("^#\\*\\s*@apiVersion", lines, value = TRUE))

  # Step 3: Find lines with @get, @post, etc. (endpoint methods)
  method_indices <- grep("^#\\*\\s*@(?:get|post|put|delete)", lines)

  # Step 4: Extract endpoint blocks
  blocks <- purrr::map(seq_along(method_indices), function(i) {
    method_idx <- method_indices[i]
    # Look back one line to get the description
    desc_idx <- method_idx - 1
    start <- desc_idx

    # Find the function() line after the method
    func_start <- which(grepl("^function\\(", lines) & seq_along(lines) > method_idx)[1]
    func_end <- which(lines == "" & seq_along(lines) > func_start)[1]
    if (is.na(func_end)) func_end <- length(lines)

    lines[start:func_end]
  })

  # Step 5: Parse each block
  endpoint_info <- purrr::map(blocks, function(block) {
    # Extract method and path
    method_line <- grep("^#\\*\\s*@(?:get|post|put|delete)", block, value = TRUE)[1]
    method <- if (!is.na(method_line)) toupper(sub("^#\\*\\s*@([a-z]+).*", "\\1", method_line)) else NA
    path <- if (!is.na(method_line)) sub("^#\\*\\s*@[a-z]+\\s+", "", method_line) else NA

    # Description is the line immediately above the method line (i.e. first line of the block)
    description_line <- block[1]
    description <- if (grepl("^#\\*", description_line) && !grepl("@", description_line)) {
      sub("^#\\*\\s*", "", description_line)
    } else {
      "No description available"
    }
    description <- trimws(description)

    # Parameters
    params <- grep("^#\\*\\s*@param", block, value = TRUE)
    params <- if (length(params) > 0) purrr::map(params, ~sub("^#\\*\\s*@param\\s+", "", .x)) else list("None")

    # Responses
    responses <- grep("^#\\*\\s*@response", block, value = TRUE)
    responses <- if (length(responses) > 0) purrr::map(responses, ~sub("^#\\*\\s*@response\\s+", "", .x)) else list("None")

    list(
      description = description,
      method = method,
      path = path,
      params = params,
      responses = responses
    )
  })

  # Step 6: Combine into final API documentation
  api_doc <- list(
    title = api_title,
    description = api_description,
    version = api_version,
    endpoints = endpoint_info
  )
}




# api_doc <- create_ApiDoc()
# api_doc

#' Generate HTML Documentation for API
#'
#' @param data A list containing the API documentation (from `create_ApiDoc`).
#' @returns HTML documentation as a character string.
#' @export
#'

create_ApiDocHTML <- function(data) {
  api_doc <- data

  purrr::walk(api_doc$endpoints, function(endpoint) {
    cat('<div class="endpoint-block">\n')

    # Method
    cat("<h3>", endpoint$method, " ", endpoint$path, "</h3>\n")

    # Description
    cat("<p><strong>Description:</strong> ", endpoint$description, "</p>\n")

    # Parameters
    if (identical(endpoint$params, list("None"))) {
      cat("<p><strong>Parameters:</strong> <em>None</em></p>\n")
    } else {
      cat("<p><strong>Parameters:</strong></p>\n<ul>\n")
      purrr::walk(endpoint$params, ~cat("<li>", .x, "</li>\n"))
      cat("</ul>\n")
    }

    # Responses
    if (identical(endpoint$responses, list("None"))) {
      cat("<p><strong>Responses:</strong> <em>None</em></p>\n")
    } else {
      cat("<p><strong>Responses:</strong></p>\n<ul>\n")
      purrr::walk(endpoint$responses, ~cat("<li>", .x, "</li>\n"))
      cat("</ul>\n")
    }

    cat("</div>\n\n")
  })
}

#create_ApiDocHTML(data = api_doc)



