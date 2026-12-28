
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 10 - ACTIVE GTFS SERVICES AND TRIPS
#
# CORRECTED VERSION: Explicit date filtering
#
# INPUT:
# data/raw/GTFS_Netherlands/*.zip
#
# OUTPUTS:
# outputs/gtfs_active_trips_summary_2027.csv
# outputs/gtfs_active_services_notes.txt
# data/processed/gtfs_active_trips_2027-01-12.csv
# data/processed/gtfs_active_trips_2027-01-16.csv
#
# No plots or QGIS files are modified.
# ============================================================

# 1. LOAD PACKAGE ---------------------------------------------

if (!requireNamespace("data.table", quietly = TRUE)) {
  stop(
    "Please install data.table first using:\n",
    "install.packages('data.table')"
  )
}

library(data.table)

# 2. SETTINGS -------------------------------------------------

gtfs_dir <- "data/raw/GTFS_Netherlands"

target_dates <- as.Date(c(
  "2027-01-12",
  "2027-01-16"
))

dir.create("outputs", showWarnings = FALSE)
dir.create(
  "data/processed",
  recursive = TRUE,
  showWarnings = FALSE
)

# 3. IDENTIFY GTFS ARCHIVE ------------------------------------

zip_files <- list.files(
  gtfs_dir,
  pattern = "\\.zip$",
  full.names = TRUE,
  ignore.case = TRUE
)

if (length(zip_files) != 1L) {
  stop(
    "Expected exactly one GTFS ZIP in ",
    gtfs_dir,
    "; found ",
    length(zip_files)
  )
}

gtfs_zip <- zip_files[1]

inventory <- utils::unzip(
  gtfs_zip,
  list = TRUE
)

find_entry <- function(file_name) {
  
  matches <- inventory$Name[
    tolower(basename(inventory$Name)) ==
      tolower(file_name)
  ]
  
  if (length(matches) != 1L) {
    stop(
      "Expected exactly one ",
      file_name,
      " in the ZIP; found ",
      length(matches)
    )
  }
  
  matches
}

required_files <- c(
  "calendar_dates.txt",
  "trips.txt",
  "routes.txt"
)

entries <- vapply(
  required_files,
  find_entry,
  character(1)
)

# 4. TEMPORARILY EXTRACT THREE FILES --------------------------

temp_dir <- tempfile("rli_gtfs_")
dir.create(temp_dir)

utils::unzip(
  gtfs_zip,
  files = unname(entries),
  exdir = temp_dir
)

paths <- file.path(
  temp_dir,
  unname(entries)
)

names(paths) <- required_files

if (!all(file.exists(paths))) {
  stop("Failed to extract required GTFS files.")
}

cat("\n========================================\n")
cat("GTFS ACTIVE SERVICE ANALYSIS\n")
cat("========================================\n\n")

cat("Archive:", basename(gtfs_zip), "\n\n")

# 5. LOAD GTFS DATA -------------------------------------------

calendar <- fread(
  paths["calendar_dates.txt"],
  select = c(
    "service_id",
    "date",
    "exception_type"
  ),
  colClasses = list(
    character = "service_id"
  )
)

trips <- fread(
  paths["trips.txt"],
  select = c(
    "trip_id",
    "service_id",
    "route_id"
  ),
  colClasses = list(
    character = c(
      "trip_id",
      "service_id",
      "route_id"
    )
  )
)

routes <- fread(
  paths["routes.txt"],
  select = c(
    "route_id",
    "route_type"
  ),
  colClasses = list(
    character = "route_id"
  )
)

cat("Calendar records:", nrow(calendar), "\n")
cat("Trip definitions:", nrow(trips), "\n")
cat("Routes:", nrow(routes), "\n\n")

# 6. VALIDATE INPUTS ------------------------------------------

stopifnot(
  !anyNA(trips$trip_id),
  !anyNA(trips$service_id),
  !anyNA(trips$route_id),
  !anyDuplicated(trips$trip_id),
  !anyDuplicated(routes$route_id),
  !anyNA(calendar$service_id),
  !anyNA(calendar$date),
  !anyNA(calendar$exception_type),
  all(calendar$exception_type %in% c(1L, 2L))
)

# Create a dedicated character column for calendar dates.

calendar[, date_text := gsub(
  "[^0-9]",
  "",
  as.character(date)
)]

stopifnot(
  all(nchar(calendar$date_text) == 8L),
  !anyDuplicated(
    calendar[, .(service_id, date_text)]
  )
)

# 7. CLASSIFY ROUTES ------------------------------------------

mode_name <- function(type) {
  
  type <- suppressWarnings(as.integer(type))
  
  result <- rep("Other/unknown", length(type))
  
  result[!is.na(type) & type == 0L] <- "Tram/light rail"
  result[!is.na(type) & type == 1L] <- "Metro"
  result[!is.na(type) & type == 2L] <- "Rail"
  result[!is.na(type) & type == 3L] <- "Bus"
  result[!is.na(type) & type == 4L] <- "Ferry"
  
  result[!is.na(type) &
           type >= 100L & type < 200L] <- "Rail"
  
  result[!is.na(type) &
           type >= 400L & type < 500L] <- "Metro"
  
  result[!is.na(type) &
           type >= 700L & type < 800L] <- "Bus"
  
  result[!is.na(type) &
           type >= 900L & type < 1000L] <- "Tram/light rail"
  
  result[!is.na(type) &
           type >= 1000L & type < 1100L] <- "Ferry"
  
  result
}

route_index <- match(
  trips$route_id,
  routes$route_id
)

if (anyNA(route_index)) {
  stop("Some trips reference unknown route IDs.")
}

trips[, route_type := routes$route_type[route_index]]
trips[, mode := mode_name(route_type)]

# 8. ANALYZE EACH DATE ----------------------------------------

summaries <- list()
trip_sets <- list()
diagnostics <- list()

for (i in seq_along(target_dates)) {
  
  target <- target_dates[i]
  
  target_date_text <- format(
    target,
    "%Y%m%d"
  )
  
  date_label <- as.character(target)
  
  cat("\n----------------------------------------\n")
  cat("Date:", date_label, "(", weekdays(target), ")\n")
  cat("----------------------------------------\n")
  
  # CRITICAL FIX:
  # Explicitly compare calendar's date_text column
  # against the target date stored outside the table.
  #
  # The previous code could select every calendar date.
  
  dated <- calendar[
    calendar[["date_text"]] == target_date_text,
  ]
  
  cat(
    "Calendar entries for this date:",
    nrow(dated),
    "\n"
  )
  
  # With no calendar.txt, type 1 records represent
  # active services; type 2 records represent removals.
  
  active_ids <- unique(
    dated$service_id[
      dated$exception_type == 1L
    ]
  )
  
  removed_ids <- unique(
    dated$service_id[
      dated$exception_type == 2L
    ]
  )
  
  active_ids <- setdiff(
    active_ids,
    removed_ids
  )
  
  if (length(active_ids) == 0L) {
    stop(
      "No active services found for ",
      date_label
    )
  }
  
  active_trips <- trips[
    trips[["service_id"]] %in% active_ids,
    .(
      trip_id,
      service_id,
      route_id,
      route_type,
      mode
    )
  ]
  
  if (nrow(active_trips) == 0L) {
    stop(
      "No trips matched active services for ",
      date_label
    )
  }
  
  # Keep trip IDs for comparing weekday and weekend.
  
  trip_sets[[date_label]] <- active_trips$trip_id
  
  summary <- active_trips[
    ,
    .(
      scheduled_trips = .N,
      distinct_routes = uniqueN(route_id),
      distinct_services = uniqueN(service_id)
    ),
    by = mode
  ]
  
  summary[, date := date_label]
  
  setcolorder(
    summary,
    c(
      "date",
      "mode",
      "scheduled_trips",
      "distinct_routes",
      "distinct_services"
    )
  )
  
  setorder(summary, -scheduled_trips)
  
  summaries[[date_label]] <- summary
  
  cat("\nSCHEDULED TRIPS BY MODE\n\n")
  print(summary)
  
  cat(
    "\nActive service IDs:",
    length(active_ids),
    "\n"
  )
  
  cat(
    "Active scheduled trips:",
    nrow(active_trips),
    "\n"
  )
  
  # Export trips for the subsequent stop-times analysis.
  
  output_path <- paste0(
    "data/processed/gtfs_active_trips_",
    date_label,
    ".csv"
  )
  
  fwrite(
    active_trips,
    output_path
  )
  
  cat("Saved:", output_path, "\n")
  
  diagnostics[[date_label]] <- data.table(
    date = date_label,
    calendar_entries = nrow(dated),
    active_services = length(active_ids),
    active_trips = nrow(active_trips)
  )
}

# 9. VERIFY WEEKDAY AND SATURDAY ARE DISTINCT ----------------

identical_sets <- setequal(
  trip_sets[["2027-01-12"]],
  trip_sets[["2027-01-16"]]
)

cat("\n========================================\n")
cat("WEEKDAY / SATURDAY COMPARISON\n")
cat("========================================\n\n")

cat(
  "Identical active trip sets:",
  identical_sets,
  "\n"
)

cat(
  "Trips only on Tuesday:",
  length(setdiff(
    trip_sets[["2027-01-12"]],
    trip_sets[["2027-01-16"]]
  )),
  "\n"
)

cat(
  "Trips only on Saturday:",
  length(setdiff(
    trip_sets[["2027-01-16"]],
    trip_sets[["2027-01-12"]]
  )),
  "\n"
)

if (identical_sets) {
  warning(
    "Tuesday and Saturday still have identical ",
    "trip sets. Investigate the GTFS calendar ",
    "before proceeding to stop-level analysis."
  )
}

# 10. SAVE COMBINED SUMMARY -----------------------------------

final_summary <- rbindlist(
  summaries,
  use.names = TRUE
)

summary_file <- paste0(
  "outputs/",
  "gtfs_active_trips_summary_2027.csv"
)

fwrite(
  final_summary,
  summary_file
)

# 11. WRITE REPRODUCIBILITY NOTES -----------------------------

notes <- c(
  "RANDSTAD LIVING INDEX - GTFS ACTIVE SERVICES",
  paste("Archive:", basename(gtfs_zip)),
  paste(
    "Archive MD5:",
    unname(tools::md5sum(gtfs_zip))
  ),
  "",
  "GTFS has calendar_dates.txt but no calendar.txt.",
  "Service activity calculated separately for each date.",
  "GTFS exception_type 1 = service added.",
  "GTFS exception_type 2 = service removed.",
  "",
  paste(
    "Tuesday active trips:",
    length(trip_sets[["2027-01-12"]])
  ),
  paste(
    "Saturday active trips:",
    length(trip_sets[["2027-01-16"]])
  ),
  paste(
    "Identical active trip sets:",
    identical_sets
  ),
  "",
  "LIMITATIONS",
  "- Counts represent scheduled trips, not stop departures.",
  "- Figures are national, not municipality-specific.",
  "- No real-time service performance is measured.",
  "- No spatial accessibility has been calculated.",
  "- No plots were generated."
)

writeLines(
  notes,
  "outputs/gtfs_active_services_notes.txt"
)

# 12. CLEAN UP TEMPORARY FILES --------------------------------

unlink(
  temp_dir,
  recursive = TRUE
)

cat("\n========================================\n")
cat("SCRIPT 10 COMPLETE\n")
cat("========================================\n\n")

cat("Saved:", summary_file, "\n")
cat("No plots generated.\n")
