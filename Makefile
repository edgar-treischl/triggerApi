ifneq (,$(wildcard .env))
    include .env
    export
endif

.PHONY: restore build upload publish check test document site release debug

# Makefile for R package development and deployment
PKG_NAME = $(shell Rscript -e "cat(desc::desc_get('Package'))")
PKG_VERSION = $(shell Rscript -e "cat(desc::desc_get('Version'))")
PKG_FILE = $(PKG_NAME)_$(PKG_VERSION).tar.gz
GITLAB_PROJECT_ID = $(shell Rscript -e "cat(desc::desc_get('GitLabID'))")

# Replace this with your actual project ID or set as an env variable
# CENTRAL_REPO_ID ?= 214893


# Restore the project dependencies from renv.lock
restore:
	Rscript -e "renv::restore()"

# Build the R package into a .tar.gz file
build:
	Rscript -e 'devtools::build(path = ".")'

# Upload the built tar.gz file to GitLab Generic Package Registry
upload:
	curl --location --header "PRIVATE-TOKEN: ${GITLAB_PAT}" \
	     --upload-file "$(PKG_FILE)" \
	     "https://gitlab.lrz.de/api/v4/projects/$(GITLAB_PROJECT_ID)/packages/generic/$(PKG_NAME)/$(PKG_VERSION)/$(PKG_FILE)"

# Publish includes build and upload
publish: build upload

# Run R CMD check via devtools
check:
	Rscript -e "devtools::check(error_on = 'error')"

# Run unit tests
test:
	Rscript -e "testthat::test_dir('tests/testthat', reporter = 'summary')"

# Install the package in the current R session
document:
	Rscript -e "devtools::document()"

# Build the pkgdown site
site:
	Rscript -e "pkgdown::build_site()"

# Create a GitLab release for the specified tag and run
release:
	@echo "==> Creating GitLab Release for tag $(TAG)"
	@if [ -z "$(TAG)" ]; then \
		echo "ERROR: You must provide a TAG (e.g., make release TAG=v1.2.0)"; \
		exit 1; \
	fi
	@git tag | grep -q "^$(TAG)$$" || (echo "==> Tag $(TAG) does not exist. Creating and pushing it..."; git tag $(TAG); git push origin $(TAG))
	@curl --fail --silent --show-error --header "PRIVATE-TOKEN: $(GITLAB_API_TOKEN)" \
	     --header "Content-Type: application/json" \
	     --data "{\"name\": \"Release $(TAG)\", \"tag_name\": \"$(TAG)\", \"description\": \"Release created from Makefile\"}" \
	     --request POST "https://gitlab.lrz.de/api/v4/projects/$(GITLAB_PROJECT_ID)/releases"


debug:
	@echo "PKG_NAME=$(PKG_NAME)"
	@echo "GITLAB_PROJECT_ID=$(GITLAB_PROJECT_ID)"
	@echo "GITLAB_API_TOKEN=$(GITLAB_API_TOKEN)"




