
# Load libraries ----------------------------------------------------------
require(pacman)
p_load(terra, fs, sf, tidyverse, arrow, SPEI, furrr, qs, gtools, stringr, glue, RColorBrewer, ggspatial)

gc(reset = T)
rm(list = ls())
options(scipen = 999, warn = -1)

# Function ----------------------------------------------------------------
calc.freq.original <- function(yr, mn, scl = 6){
  
  # yr = 2026
  # mn = '09'
  
  ## To filter the files
  cat('To process: ', yr, '-', mn, '\n')
  rstr <- spei[[grep(paste0(yr, '-', mn), names(spei))]]
  rstr <- terra::ifel(is.infinite(rstr), NA, rstr)
  rstr <- terra::setMinMax(rstr, force = TRUE)
  
  ## To read the raster
  frqn <- map(.x = 1:nlyr(rstr), .f = function(i){
    
    ## To start
    cat('File process: ', names(rstr[[i]]), '\n')
    
    ## To read the raster and extract by mask (harvested zone)
    trra <- rstr[[i]]
    clsf <- terra::classify(trra, mtrx, right = T)
    clsf <- terra::crop(clsf, hrvs)
    clsf <- terra::mask(clsf, hrvs)
    
    ## Zonal
    cntn <- terra::zonal(x = hrvs, clsf, fun = 'sum', na.rm = T)
    cntn <- mutate(cntn, file = names(trra))
    cntn <- dplyr::select(cntn, file, everything())
    colnames(cntn) <- c('file', 'class_spei', 'value_has')
    return(cntn)
    
  })
  
  ## To join the tables into only one
  frqn <- bind_rows(frqn)
  frqn <- mutate(frqn, value_has = round(value_has, digits = 0))
  frqn <- as_tibble(frqn)
  
  ## To write the table (one file per month, in the root folder)
  dout <- './data/tbl/count_area_spei_harvested'
  write.csv(x = frqn, file = glue('{dout}/harvested-spei{scl}_{yr}-{mn}.csv'), row.names = FALSE)
  return(frqn)
  
}

# Load data ---------------------------------------------------------------

## Date [year + month]
year  <- 2026
month <- '09'

## Harvested data
hrvs <- terra::rast('./data/harvested/downscaled_world_v2.tif')
names(hrvs) <- 'harvested'

## SPEI 6
spei <- terra::rast(glue('./data/spei/spei6_2021-2026_base_2001-2020_{year}-{month}.tif'))

## Matrix
mtrx <- matrix(c(-Inf, -2,   1, -2,   -1.5, 2, -1.5, -1,   3, -1,   1,    4, 1,    1.5,  5, 1.5,  2,    6, 2,    Inf,  7), ncol = 3, byrow = TRUE)

# To apply the function ---------------------------------------------------
frqn <- calc.freq.original(yr = year, mn = month, scl = 6)

# Join all into only one --------------------------------------------------
dout <- './data/tbl/count_area_spei_harvested'
full <- dir_ls(dout, regexp = '.csv$') %>% map(read_csv, show_col_types = FALSE) %>% bind_rows()
dir_create(glue('{dout}/full'))
write.csv(full, glue('{dout}/full/spei6_tble_2001-{year}{month}.csv'), row.names = FALSE)

## Check: no month counted twice (max 7 classes per file)
full %>% count(file) %>% filter(n > 7)
full |> 
  tail(20)
full %>% filter(file == 'spei_2026-09')
