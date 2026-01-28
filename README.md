
<!-- README.md is generated from README.Rmd. Please edit that file -->

# trigger <img src="man/figures/logo.png" align="right" width="225"/>

This package is deprecated. Archive only.

<!-- badges: start -->

<!-- badges: end -->

The **Trigger Validation Framework** is a modular system for running,
tracking, and managing data validation workflows. The `trigger` package
provides a RESTful API built with [plumber](https://www.rplumber.io/) to
run data validation pipelines in a Dockerized environment. In a typical
workflow, the `trigger` API is being called to run validation pipelines
during key events such as a table update or a merge request, helping
prevent poor-quality data from being merged into production.

🔐 **Authentication Required**

Please note: The API uses a GitLab API `token` for authentication. The
token *must have the `api` scope* to authorize access to your account.
See the sp3ctr package documentation for more information.

## Key Features of trigger

- 🚀 **RESTful API for validation workflows**  
- 🕵️‍♂️ **Authentication & access control** via GitLab API
- 🐳 **Dockerized environment** for consistent and isolated validation
  execution
- ⚙️ **CI/CD Integration via GitLab**

## 🚀 How to Use the API

1.  Use any *HTTP client* to call the API (e.g., in a CI/CD job). See
    the getting started section for more information about the
    endpoints.

2.  The [sp3ctr](https://edgar-treischl.pages.gitlab.lrz.de/sp3ctr/)
    package provides wrapper functions to interact with the API
    endpoints via R. For example, use the `trigger_validate()` function
    to trigger a validation pipeline for a specific table. This function
    internally calls the API endpoint to start the validation process.

``` r
library(sp3ctr)
trigger_validate(table_name = "penguins", token = Sys.getenv("GITLAB_API_TOKEN"))
```
