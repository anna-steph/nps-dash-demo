# Define database connections

# Libraries and params ----------------------------------------------------

.libPaths("Rlibrary/")

library(pool)
library(DBI)
library(RSQLite)

# Database connections ----------------------------------------------------

message("nps pool")

nps_pool <- pool::dbPool(
  RSQLite::SQLite(),
  dbname = "data/nps_demo.sqlite3"
)

onStop(function() {
  poolClose(nps_pool)
})
