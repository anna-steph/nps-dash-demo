message("libPaths")

.libPaths("Rlibrary/")

# Libraries ------------------------------------------------------------------

message("Libraries")

libraries <- c("shiny", "DBI", "shinythemes", "shinyjs", "htmlwidgets", "shinycssloaders",
               "readxl", "httr", "tidyr", "dplyr", "dbplyr", "pool", "memoise",
               "stringr", "ggplot2", "data.table", "RSQLite", "rhandsontable", "purrr", "DT")

sapply(libraries, library, character.only = TRUE)

# Parameters and reference tables ----------------------------------------

dash_name <- "nps-shiny-demo"

# Options

options(scipen = 999) # turns off scientific notation

message("Functions")

files <- list.files("R/", full.names = TRUE)
sapply(files, source)

message("References")

# Load readmes

readmes <- c("dt", "rhandson")

purrr::walk(
  .x = readmes,
  .f = ~ assign(paste0({{.}}, "_readme"),
                includeMarkdown(paste0("readmes/", {{.}}, "_readme.md")),
                envir = .GlobalEnv)
)

message("Flat files and lookup tables")

# State input choices from db
state_choices <- nps_pool %>%
  tbl("nps_demo") %>%
  select(state) %>%
  collect() %>%
  distinct(state) %>%
  arrange(state)

# Region input choices from db
region_choices <- nps_pool %>%
  tbl("nps_demo") %>%
  select(region) %>%
  collect() %>%
  distinct(region) %>%
  arrange(region)

# Park type input choices from db
park_type_choices <- nps_pool %>%
  tbl("nps_demo") %>%
  select(park_type) %>%
  collect() %>%
  distinct(park_type) %>%
  arrange(park_type)

message("Folder locations")

logpath <- paste0(getwd(), "/", "logs/")

message("Default state")

default_state <- "CA"
