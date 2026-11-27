
## Author: Fabio Castro - Llanos
## Alliance Bioversity CIAT / 2026
## Check if CHIRPS v3.0 and AgERA5 ETo are available for the previous month

# Load libraries ----------------------------------------------------------
require(pacman)
pacman::p_load(glue, fs, httr, tidyverse)

g <- gc(reset = T)
rm(list = ls())
options(scipen = 999, warn = -1)

# Year + Month (previous month to Sys.Date) -------------------------------
date <- floor_date(Sys.Date(), 'month') - months(1)
year <- lubridate::year(date)
mnth <- sprintf('%02d', lubridate::month(date))
ndys <- unname(days_in_month(date))
cat('To check: ', year, '-', mnth, ' (', ndys, ' days)\n')

# 1. CHIRPS v3.0 (server) -------------------------------------------------
bhtp <- glue('https://data.chc.ucsb.edu/products/CHIRPS/v3.0/daily/final/rnl/{year}')
html <- tryCatch(readLines(bhtp, warn = F), error = function(e) '')
chrp <- str_extract_all(html, glue('chirps-v3\\.0\\.rnl\\.{year}\\.{mnth}\\.[0-9]{{2}}\\.tif')) %>% unlist() %>% unique()

# 2. AgERA5 ETo (server) --------------------------------------------------
## The CDS constraints endpoint returns the valid days for year + month
urla <- 'https://cds.climate.copernicus.eu/api/retrieve/v1/processes/sis-agrometeorological-indicators/constraints'
rqst <- list(inputs = list(variable = 'reference_evapotranspiration', version = '2_0', year = as.character(year), month = mnth))
resp <- tryCatch(POST(urla, body = rqst, encode = 'json', timeout(60)), error = function(e) NULL)
agra <- if(is.null(resp) || http_error(resp)) character(0) else unlist(content(resp)$day)

# 3. Local files (already downloaded) -------------------------------------
lchr <- list.files(glue('./data/chirps_v3.0/daily/{year}'), pattern = glue('rnl\\.{year}\\.{mnth}\\..*\\.tif$'))
lagr <- list.files(glue('./data/agera5/eto/daily/{year}'), pattern = glue('AgERA5_{year}{mnth}.*\\.nc$'))

# Summary -----------------------------------------------------------------
smmr <- tibble(source = c('CHIRPS v3.0', 'AgERA5 ETo'), days_month = ndys, server = c(length(chrp), length(agra)), local = c(length(lchr), length(lagr)))
smmr <- mutate(smmr, available = server == days_month, downloaded = local == days_month)
print(smmr)
if(all(smmr$available)) cat('Both sources ready for ', year, '-', mnth, '\n') else cat('Not ready yet, check again later\n')

