# Dockerfile for building trigger with Ocopussy and Spectr
FROM rocker/r-ver:latest

# Set environment variables for non-interactive installation
ARG GITLAB_PAT
ENV GITLAB_PAT=${GITLAB_PAT}

# Install system libraries needed by common R packages
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    # for httr, curl, blastula
    libcurl4-openssl-dev \
    # for httr, blastula
    libssl-dev \
    # for xml parsing (yaml, config)
    libxml2-dev \
    # for RPostgres (PostgreSQL client libraries)
    libpq-dev \
    # for ggplot2 (text rendering)
    libfontconfig1-dev \
    # for ggplot2 (fonts)
    libfreetype6-dev \
    # for ggplot2 (PNG graphics)
    libpng-dev \
    # for ggplot2 (TIFF support)
    libtiff5-dev \
    # for ggplot2 (JPEG support)
    libjpeg-dev \
    && apt-get clean && rm -rf /var/lib/apt/lists/*


# Install pak
RUN R -e "install.packages(c('pak'), repos = 'https://cran.rstudio.com')"
RUN R -e "pak::pkg_install(c('renv', 'remotes', 'pkgdown'))"


# Install Ocopussy
#RUN git clone https://gitlab-ci-token:${edgarToken}@gitlab.lrz.de/edgar-treischl/octopussy.git /octopussy
#RUN R -e "renv::restore(lockfile = '/octopussy/renv.lock', prompt = FALSE)"
#RUN R -e "remotes::install_local('/octopussy')"

# Install sp3ctr
#RUN git clone https://gitlab-ci-token:${edgarToken}@gitlab.lrz.de/edgar-treischl/sp3ctr.git /sp3ctr
#RUN R -e "renv::restore(lockfile = '/sp3ctr/renv.lock', prompt = FALSE)"
#RUN R -e "remotes::install_local('/sp3ctr')"

RUN Rscript -e "remotes::install_gitlab('edgar-treischl/octopussy', host = 'gitlab.lrz.de', auth_token = Sys.getenv('GITLAB_PAT')); \
                remotes::install_gitlab('edgar-treischl/sp3ctr', host = 'gitlab.lrz.de', auth_token = Sys.getenv('GITLAB_PAT')); \
                remotes::install_gitlab('qa1/AmtSchulLabels', host = 'gitlab.lrz.de', auth_token = Sys.getenv('GITLAB_PAT'))"

# Set working directory
WORKDIR /app

# Copy your R package source code into the image
COPY . /app

# Install the local package
RUN R -e "pak::local_install('.')"

# Expose the port used by your Plumber API
EXPOSE 8000

# Set the default command to run your API
ENTRYPOINT ["Rscript", "-e"]
CMD ["source(system.file('api', 'run_plumber.R', package = 'trigger'))"]



#HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
#  CMD curl --fail http://localhost:8000/__docs__/ || exit 1


