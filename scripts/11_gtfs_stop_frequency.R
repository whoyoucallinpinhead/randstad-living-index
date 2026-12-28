
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 11 - GTFS STOP-LEVEL SERVICE FREQUENCY
#
# Study cities:
# Delft, Den Haag, Leiden, Rotterdam, Utrecht
# Amsterdam = unscored benchmark
#
# Dates:
# Tuesday 2027-01-12: 07:00-09:00, 19:00-21:00
# Saturday 2027-01-16: 12:00-14:00
#
# Outputs:
# data/processed/gtfs_stop_frequency_2027.csv
# data/processed/gtfs_stop_frequency_2027.gpkg
# outputs/gtfs_stop_frequency_summary_2027.csv
# outputs/gtfs_stop_frequency_notes.txt
#
# No plots. Existing files are not modified except
# Script 11's own outputs on subsequent reruns.
# ============================================================

# 1. PACKAGES -------------------------------------------------

needed <- c("DBI", "duckdb", "sf")

missing <- needed[
  !vapply(
    needed,
    requireNamespace,
    logical(1),
    quietly = TRUE
  )
]

if (length(missing)) {
  stop(
    "Install missing packages: ",
    paste(missing, collapse = ", ")
  )
}

library(sf)

# 2. FILE PATHS -----------------------------------------------

gtfs_dir <- "data/raw/GTFS_Netherlands"

municipal_path <- paste0(
  "data/processed/",
  "randstad_gemeenten_2024.gpkg"
)

tuesday_path <- paste0(
  "data/processed/",
  "gtfs_active_trips_2027-01-12.csv"
)

saturday_path <- paste0(
  "data/processed/",
  "gtfs_active_trips_2027-01-16.csv"
)

output_csv <- paste0(
  "data/processed/",
  "gtfs_stop_frequency_2027.csv"
)

output_gpkg <- paste0(
  "data/processed/",
  "gtfs_stop_frequency_2027.gpkg"
)

summary_path <- paste0(
  "outputs/",
  "gtfs_stop_frequency_summary_2027.csv"
)

notes_path <- paste0(
  "outputs/",
  "gtfs_stop_frequency_notes.txt"
)

required_paths <- c(
  municipal_path,
  tuesday_path,
  saturday_path
)

if (!all(file.exists(required_paths))) {
  stop(
    "Missing required files:\n",
    paste(
      required_paths[!file.exists(required_paths)],
      collapse = "\n"
    )
  )
}

dir.create(
  "outputs",
  showWarnings = FALSE,
  recursive = TRUE
)

# 3. IDENTIFY GTFS ZIP ----------------------------------------

zip_files <- list.files(
  gtfs_dir,
  pattern = "\\.zip$",
  full.names = TRUE,
  ignore.case = TRUE
)

if (length(zip_files) != 1L) {
  stop("Expected exactly one GTFS ZIP.")
}

gtfs_zip <- zip_files[1]

inventory <- unzip(gtfs_zip, list = TRUE)

find_entry <- function(filename) {
  
  matches <- inventory$Name[
    tolower(basename(inventory$Name)) ==
      tolower(filename)
  ]
  
  if (length(matches) != 1L) {
    stop(
      "Expected exactly one ",
      filename,
      " in archive."
    )
  }
  
  matches
}

cat("\n========================================\n")
cat("SCRIPT 11: GTFS STOP FREQUENCY\n")
cat("========================================\n\n")

# 4. DEFINE GEOGRAPHIC STUDY AREA -----------------------------

cities <- st_read(
  municipal_path,
  quiet = TRUE
)

if (is.na(st_crs(cities))) {
  stop("Municipality layer has no CRS.")
}

# All six municipalities are included.
# Create a 2 km buffer to retain nearby stops
# outside municipal borders.

cities_rd <- st_transform(
  cities,
  28992
)

study_buffer <- st_buffer(
  st_union(st_geometry(cities_rd)),
  2000
)

study_bbox <- st_bbox(
  st_transform(study_buffer, 4326)
)

cat(
  "Study area: six cities plus 2 km buffer.\n"
)

# 5. TEMPORARY GTFS EXTRACTION --------------------------------

temp_dir <- tempfile("rli_gtfs11_")

dir.create(temp_dir)

# This cleanup runs even if the script errors.
# The original ZIP is never changed.

run_analysis <- function() {
  
  on.exit(
    unlink(temp_dir, recursive = TRUE),
    add = TRUE
  )
  
  files_needed <- c(
    "stops.txt",
    "stop_times.txt"
  )
  
  entries <- vapply(
    files_needed,
    find_entry,
    character(1)
  )
  
  cat(
    "\nExtracting stops and stop_times...",
    "\nThis may take several minutes.\n"
  )
  
  unzip(
    gtfs_zip,
    files = unname(entries),
    exdir = temp_dir
  )
  
  stop_path <- file.path(
    temp_dir,
    entries[["stops.txt"]]
  )
  
  times_path <- file.path(
    temp_dir,
    entries[["stop_times.txt"]]
  )
  
  if (!all(file.exists(c(stop_path, times_path)))) {
    stop("GTFS extraction failed.")
  }
  
  # 6. START DUCKDB -------------------------------------------
  
  cat("\nStarting DuckDB...\n")
  
  db_path <- file.path(
    temp_dir,
    "gtfs_analysis.duckdb"
  )
  
  con <- DBI::dbConnect(
    duckdb::duckdb(),
    dbdir = db_path
  )
  
  on.exit(
    DBI::dbDisconnect(con, shutdown = TRUE),
    add = TRUE
  )
  
  # Set a conservative memory target.
  DBI::dbExecute(
    con,
    "SET memory_limit = '2GB'"
  )
  
  # Allow temporary disk use for large joins.
  DBI::dbExecute(
    con,
    paste0(
      "SET temp_directory = '",
      gsub("'", "''", temp_dir),
      "/duckdb_tmp'"
    )
  )
  
  sql_path <- function(path) {
    gsub(
      "'",
      "''",
      normalizePath(path, mustWork = TRUE),
      fixed = TRUE
    )
  }
  
  # 7. READ STOPS AND FILTER GEOGRAPHIC AREA ------------------
  
  cat("\nReading stop locations...\n")
  
  DBI::dbExecute(
    con,
    sprintf(
      paste0(
        "CREATE TEMP TABLE stops_all AS ",
        "SELECT ",
        "stop_id, stop_name, ",
        "TRY_CAST(stop_lat AS DOUBLE) AS lat, ",
        "TRY_CAST(stop_lon AS DOUBLE) AS lon, ",
        "location_type, parent_station ",
        "FROM read_csv(",
        "'%s', all_varchar=true)"
      ),
      sql_path(stop_path)
    )
  )
  
  bbox <- as.numeric(study_bbox)
  
  # bbox order: xmin, ymin, xmax, ymax
  DBI::dbExecute(
    con,
    sprintf(
      paste0(
        "CREATE TEMP TABLE stops_near AS ",
        "SELECT * FROM stops_all ",
        "WHERE lon BETWEEN %.8f AND %.8f ",
        "AND lat BETWEEN %.8f AND %.8f ",
        "AND (location_type IS NULL ",
        "OR location_type = '' ",
        "OR location_type = '0')"
      ),
      bbox[1], bbox[3],
      bbox[2], bbox[4]
    )
  )
  
  stop_count <- DBI::dbGetQuery(
    con,
    "SELECT COUNT(*) AS n FROM stops_near"
  )$n
  
  cat(
    "Candidate boarding stops:",
    stop_count,
    "\n"
  )
  
  if (stop_count == 0) {
    stop("No stops found in study area.")
  }
  
  # 8. READ VERIFIED ACTIVE TRIP LISTS ------------------------
  
  cat("\nLoading active trip IDs...\n")
  
  DBI::dbExecute(
    con,
    sprintf(
      paste0(
        "CREATE TEMP TABLE active_tuesday AS ",
        "SELECT trip_id, mode ",
        "FROM read_csv(",
        "'%s', all_varchar=true)"
      ),
      sql_path(tuesday_path)
    )
  )
  
  DBI::dbExecute(
    con,
    sprintf(
      paste0(
        "CREATE TEMP TABLE active_saturday AS ",
        "SELECT trip_id, mode ",
        "FROM read_csv(",
        "'%s', all_varchar=true)"
      ),
      sql_path(saturday_path)
    )
  )
  
  # 9. PREPARE STOP TIMES -------------------------------------
  
  # This is the largest step.
  # DuckDB reads the 1 GB CSV from disk.
  #
  # We retain:
  # - Trip ID
  # - Stop ID
  # - Departure time
  # - Pickup type
  #
  # We first restrict to candidate stops and
  # the three requested time windows.
  
  cat(
    "\nProcessing national stop times...",
    "\nThis is the slowest step.\n"
  )
  
  times_sql <- sprintf(
    paste0(
      "CREATE TEMP TABLE selected_times AS ",
      "SELECT ",
      "t.trip_id, t.stop_id, ",
      "t.departure_time, ",
      "t.pickup_type, ",
      "TRY_CAST(",
      "split_part(t.departure_time, ':', 1) ",
      "AS INTEGER) AS dep_hour, ",
      "TRY_CAST(",
      "split_part(t.departure_time, ':', 2) ",
      "AS INTEGER) AS dep_minute ",
      "FROM read_csv(",
      "'%s', all_varchar=true) t ",
      "INNER JOIN stops_near s ",
      "ON t.stop_id = s.stop_id ",
      "WHERE t.departure_time IS NOT NULL ",
      "AND (t.pickup_type IS NULL ",
      "OR t.pickup_type = '' ",
      "OR t.pickup_type = '0')"
    ),
    sql_path(times_path)
  )
  
  DBI::dbExecute(
    con,
    times_sql
  )
  
  # Valid scheduled departure minutes, including
  # GTFS times above 24:00 where applicable.
  #
  # We use service-day clock times, not
  # real-time observations.
  
  DBI::dbExecute(
    con,
    paste0(
      "CREATE TEMP TABLE timed_stops AS ",
      "SELECT trip_id, stop_id, ",
      "dep_hour * 60 + dep_minute ",
      "AS departure_minute ",
      "FROM selected_times ",
      "WHERE dep_hour BETWEEN 0 AND 47 ",
      "AND dep_minute BETWEEN 0 AND 59"
    )
  )
  
  # 10. COUNT DEPARTURES BY PERIOD AND MODE -------------------
  
  cat("\nCounting departures by period...\n")
  
  periods <- data.frame(
    period = c(
      "weekday_morning",
      "weekday_evening",
      "saturday_midday"
    ),
    active_table = c(
      "active_tuesday",
      "active_tuesday",
      "active_saturday"
    ),
    start_minute = c(
      7 * 60,
      19 * 60,
      12 * 60
    ),
    end_minute = c(
      9 * 60,
      21 * 60,
      14 * 60
    )
  )
  
  period_results <- list()
  
  for (i in seq_len(nrow(periods))) {
    
    p <- periods[i, ]
    
    cat("Period:", p$period, "\n")
    
    query <- sprintf(
      paste0(
        "SELECT ",
        "t.stop_id, a.mode, ",
        "COUNT(*) AS departures ",
        "FROM timed_stops t ",
        "INNER JOIN %s a ",
        "ON t.trip_id = a.trip_id ",
        "WHERE t.departure_minute >= %d ",
        "AND t.departure_minute < %d ",
        "GROUP BY t.stop_id, a.mode"
      ),
      p$active_table,
      p$start_minute,
      p$end_minute
    )
    
    result <- DBI::dbGetQuery(
      con,
      query
    )
    
    result$period <- p$period
    
    period_results[[i]] <- result
  }
  
  combined <- do.call(
    rbind,
    period_results
  )
  
  if (is.null(combined) || nrow(combined) == 0) {
    stop("No scheduled departures matched.")
  }
  
  # 11. PIVOT INTO GIS-FRIENDLY WIDE FORMAT -------------------
  
  cat("\nPreparing stop-level output...\n")
  
  library(data.table)
  
  combined_dt <- as.data.table(combined)
  
  combined_dt[
    ,
    metric := paste(period, mode, sep = "__")
  ]
  
  wide <- dcast(
    combined_dt,
    stop_id ~ metric,
    value.var = "departures",
    fill = 0,
    fun.aggregate = sum
  )
  
  stop_data <- DBI::dbGetQuery(
    con,
    paste0(
      "SELECT stop_id, stop_name, lat, lon, ",
      "parent_station ",
      "FROM stops_near"
    )
  )
  
  stop_data <- as.data.table(stop_data)
  
  final <- merge(
    stop_data,
    wide,
    by = "stop_id",
    all.x = TRUE
  )
  
  metric_columns <- setdiff(
    names(final),
    c(
      "stop_id",
      "stop_name",
      "lat",
      "lon",
      "parent_station"
    )
  )
  
  for (col in metric_columns) {
    set(
      final,
      which(is.na(final[[col]])),
      col,
      0
    )
  }
  
  # All counts cover two-hour periods.
  # Add total departures and departures/hour.
  
  for (period in periods$period) {
    
    cols <- grep(
      paste0("^", period, "__"),
      names(final),
      value = TRUE
    )
    
    total_name <- paste0(
      period,
      "_departures"
    )
    
    hourly_name <- paste0(
      period,
      "_per_hour"
    )
    
    final[
      ,
      (total_name) := rowSums(
        .SD,
        na.rm = TRUE
      ),
      .SDcols = cols
    ]
    
    final[
      ,
      (hourly_name) :=
        get(total_name) / 2
    ]
  }
  
  # 12. SAVE CSV ----------------------------------------------
  
  fwrite(
    final,
    output_csv
  )
  
  cat("Saved CSV:", output_csv, "\n")
  
  # 13. CREATE QGIS GEOPACKAGE --------------------------------
  
  geo <- st_as_sf(
    as.data.frame(final),
    coords = c("lon", "lat"),
    crs = 4326,
    remove = FALSE
  )
  
  # Project to Dutch national coordinate system.
  geo <- st_transform(
    geo,
    28992
  )
  
  # Keep only stops inside the actual buffered
  # six-city geometry, not the entire bounding box.
  inside <- lengths(
    st_intersects(geo, study_buffer)
  ) > 0
  
  geo <- geo[inside, ]
  
  # GeoPackage is a spatial data file QGIS can read.
  if (file.exists(output_gpkg)) {
    file.remove(output_gpkg)
  }
  
  st_write(
    geo,
    output_gpkg,
    layer = "gtfs_stop_frequency_2027",
    quiet = TRUE
  )
  
  cat(
    "Saved GeoPackage:",
    output_gpkg,
    "\n"
  )
  
  # 14. SAVE SUMMARY ------------------------------------------
  
  summary <- data.frame(
    period = periods$period,
    date = c(
      "2027-01-12",
      "2027-01-12",
      "2027-01-16"
    ),
    total_departures = vapply(
      periods$period,
      function(period) {
        sum(
          geo[[paste0(
            period,
            "_departures"
          )]],
          na.rm = TRUE
        )
      },
      numeric(1)
    ),
    stops_with_service = vapply(
      periods$period,
      function(period) {
        sum(
          geo[[paste0(
            period,
            "_departures"
          )]] > 0,
          na.rm = TRUE
        )
      },
      integer(1)
    )
  )
  
  write.csv(
    summary,
    summary_path,
    row.names = FALSE
  )
  
  print(summary)
  
  # 15. RECORD METHODOLOGY ------------------------------------
  
  notes <- c(
    "RANDSTAD LIVING INDEX - GTFS STOP FREQUENCY",
    paste("Archive:", basename(gtfs_zip)),
    "Study cities: Delft, Den Haag, Leiden, Rotterdam, Utrecht, Amsterdam",
    "Amsterdam is an unscored benchmark.",
    "Geography: municipal polygons plus 2 km buffer.",
    "Coordinate reference system: EPSG:28992.",
    "",
    "Periods:",
    "Tuesday 2027-01-12 07:00-09:00",
    "Tuesday 2027-01-12 19:00-21:00",
    "Saturday 2027-01-16 12:00-14:00",
    "",
    "Counts: scheduled boarding-eligible stop departures.",
    "Pickup type 0 or blank included.",
    "Parent stations are excluded from stop counting.",
    "Output retains individual stop/platform records.",
    "Departures per hour = two-hour departures / 2.",
    "",
    "LIMITATIONS:",
    "- No walking-network access calculated.",
    "- No population-weighted access calculated.",
    "- No vehicle capacity or crowding information.",
    "- No real-time delays or cancellations.",
    "- No service reliability analysis.",
    "- Platform-level stop counts may overlap.",
    "- Straight-line 2 km buffer is for data extraction only.",
    "- GTFS service-day times are used.",
    "- Frequency windows do not capture full-day service.",
    "- Zero counts mean no matching scheduled departures",
    "  in the specified window, not necessarily no transit.",
    "- Counts represent stop calls, not unique routes.",
    "- Feed is a timetable snapshot, not observed operation."
  )
  
  writeLines(
    notes,
    notes_path
  )
  
  cat("\n========================================\n")
  cat("SCRIPT 11 COMPLETE\n")
  cat("========================================\n")
  
  cat(
    "GIS stops exported:",
    nrow(geo),
    "\n"
  )
  
  cat("No plots generated.\n")
  
  invisible(summary)
}

# 16. RUN -----------------------------------------------------

gtfs_stop_results <- run_analysis()
