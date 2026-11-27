
## Author: Fabio Castro - Llanos 
## Alliance Bioversity CIAT / 2026

# Libraries ---------------------------------------------------------------
source('libraries.R')

# Year + Month ------------------------------------------------------------
year <- 2026
mnth <- 10

# 1. Precipitation --------------------------------------------------------

# Parameters --------------------------------------------------------------
bhtp <- 'https://data.chc.ucsb.edu/products/CHIRPS/v3.0/daily/final/rnl/2026'
dout <- glue('./data/chirps_v3.0/daily/{year}'); dir_create(dout)

# Build the daily file names ----------------------------------------------
## Pattern: chirps-v3.0.rnl.2026.09.DD.tif  (uncompressed .tif, with 'rnl')
days <- sprintf('%02d', 1:31)
flsn <- glue('chirps-v3.0.rnl.{year}.{sprintf("%02d", mnth)}.{days}.tif')
urls <- glue('{bhtp}/{flsn}')
urls <- as.character(urls)

'https://data.chc.ucsb.edu/products/CHIRPS/v3.0/daily/final/rnl/2026/chirps-v3.0.rnl.2026.01.01.tif'

# Download loop -----------------------------------------------------------
walk2(.x = urls, .y = flsn, .f = function(url, fln){
  dst <- glue('{dout}/{fln}')
  if(file_exists(dst)){ cat('Already there: ', fln, '\n'); return(invisible()) }
  cat('Downloading: ', fln, '\n')
  res <- tryCatch(download.file(url, destfile = dst, mode = 'wb', quiet = TRUE),
                  error = function(e) e, warning = function(w) w)
  if(inherits(res, c('error', 'warning'))){
    cat('  >> Failed: ', fln, ' | ', conditionMessage(res), '\n')
    if(file_exists(dst)) file_delete(dst)
  }
})
cat('Finish!\n')

# Potential Evapotranspiration --------------------------------------------

# AgERA5 ------------------------------------------------------------------

## To configurate the cdsapi
reticulate::py_config() 
reticulate::py_install('cdsapi')
library(ecmwfr)

## Key [API]
wf_set_key(key = 'e1a4b5de-2870-462e-937d-d905ff18c850')

## 
cdsapi <- import('cdsapi')
clnt   <- cdsapi$Client()
yr     <- year
mn     <- ifelse(mnth < 10, paste0('0', mnth), mnth)

## Output file
dout <- './data/agera5/eto/daily/2026'; dir_create(dout)
dst  <- glue('{dout}/agera5_eto_{year}-{mn}.zip')
day  <- as.list(sprintf('%02d', c(8:12, 17:31)))

## To download
clnt$retrieve(
  'sis-agrometeorological-indicators',
  list(
    variable = 'reference_evapotranspiration',
    year     = as.character(yr),
    month    = sprintf('%02d', mnth),
    day      = day,
    version  = '2_0',
    format   = 'zip'
  ),
  dst
)

# To unzip ----------------------------------------------------------------
unzip(zipfile = dst, exdir = dout)

fls <- list.files('./data/agera5/eto/daily/2026')
fls <- grep(paste0(yr, mn), fls, value = T)

file.remove(dst)




