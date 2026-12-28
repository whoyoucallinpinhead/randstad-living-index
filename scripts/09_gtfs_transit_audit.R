
# ============================================================
# RANDSTAD LIVING INDEX
# 09 - NETHERLANDS GTFS TRANSIT AUDIT
#
# PURPOSE:
# Check the national GTFS feed before transit analysis.
#
# DOES NOT:
# - Modify the original GTFS ZIP
# - Create any plots
# - Change scripts 01-08
# - Extract the entire national dataset
#
# OUTPUTS:
# outputs/gtfs_structure_audit.csv
# outputs/gtfs_audit_notes.txt
# ============================================================

# 1. DEFINE PROJECT PATHS -------------------------------------

gtfs_dir <- "data/raw/GTFS_Netherlands"

stopifnot(dir.exists(gtfs_dir))

dir.create(
  "outputs",
  recursive = TRUE,
  showWarnings = FALSE
)

# Find downloaded ZIP automatically.
zip_files <- list.files(
  gtfs_dir,
  pattern = "\\.zip$",
  full.names = TRUE,
  ignore.case = TRUE
)

if (length(zip_files) == 0) {
  stop(
    "No ZIP found in: ", gtfs_dir,
    "\nCheck the download's actual filename."
  )
}

# If there are multiple ZIPs, choose the newest file.
zip_files <- zip_files[
  order(file.info(zip_files)$mtime, decreasing = TRUE)
]

gtfs_zip <- zip_files[1]

cat("\n========================================\n")
cat("GTFS TRANSIT AUDIT\n")
cat("========================================\n\n")

cat("Selected archive:\n", gtfs_zip, "\n\n")

cat(
  "Compressed size:",
  round(file.info(gtfs_zip)$size / 1024^2, 1),
  "MB\n\n"
)

if (length(zip_files) > 1) {
  cat(
    "NOTE: Multiple ZIPs found.",
    "Selected the most recently modified.\n\n"
  )
}

# 2. INSPECT ZIP CONTENTS -------------------------------------

zip_inventory <- tryCatch(
  utils::unzip(gtfs_zip, list = TRUE),
  error = function(e) {
    stop(
      "Cannot read ZIP archive: ",
      conditionMessage(e)
    )
  }
)

stopifnot(
  nrow(zip_inventory) > 0,
  all(c("Name", "Length") %in% names(zip_inventory))
)

zip_inventory$base_name <- tolower(
  basename(zip_inventory$Name)
)

cat(
  "Total ZIP entries:",
  nrow(zip_inventory),
  "\n"
)

# Find specific GTFS files, including files inside
# a nested folder within the ZIP.

find_entry <- function(file_name) {
  
  matches <- which(
    zip_inventory$base_name == tolower(file_name)
  )
  
  if (length(matches) == 0) {
    return(NA_character_)
  }
  
  if (length(matches) > 1) {
    cat(
      "WARNING: Multiple entries named",
      file_name,
      "- using shortest internal path.\n"
    )
    
    matches <- matches[
      order(nchar(zip_inventory$Name[matches]))
    ]
  }
  
  zip_inventory$Name[matches[1]]
}

# 3. INVENTORY ALL IMPORTANT GTFS FILES -----------------------

expected <- c(
  "agency.txt",
  "stops.txt",
  "routes.txt",
  "trips.txt",
  "stop_times.txt",
  "calendar.txt",
  "calendar_dates.txt",
  "feed_info.txt",
  "transfers.txt",
  "shapes.txt",
  "frequencies.txt"
)

audit <- data.frame(
  file = expected,
  entry = vapply(
    expected,
    find_entry,
    character(1)
  ),
  stringsAsFactors = FALSE
)

audit$present <- !is.na(audit$entry)

audit$uncompressed_mb <- vapply(
  audit$entry,
  function(entry) {
    
    if (is.na(entry)) return(NA_real_)
    
    idx <- match(
      entry,
      zip_inventory$Name
    )
    
    round(
      zip_inventory$Length[idx] / 1024^2,
      2
    )
  },
  numeric(1)
)

cat("\nGTFS FILE INVENTORY\n\n")

print(
  audit[, c(
    "file",
    "present",
    "uncompressed_mb"
  )],
  row.names = FALSE
)

write.csv(
  audit,
  "outputs/gtfs_structure_audit.csv",
  row.names = FALSE
)

# 4. CHECK ESSENTIAL FILES ------------------------------------

required <- c(
  "agency.txt",
  "stops.txt",
  "routes.txt",
  "trips.txt",
  "stop_times.txt"
)

missing_required <- required[
  !required %in% audit$file[audit$present]
]

calendar_available <- any(
  audit$present[
    audit$file %in% c(
      "calendar.txt",
      "calendar_dates.txt"
    )
  ]
)

if (length(missing_required) > 0) {
  stop(
    "Missing essential GTFS files: ",
    paste(missing_required, collapse = ", ")
  )
}

if (!calendar_available) {
  stop(
    "Neither calendar.txt nor",
    " calendar_dates.txt was found."
  )
}

cat("\nPASS: Essential GTFS files are present.\n")

# 5. READ SMALL SAMPLES DIRECTLY FROM THE ZIP -----------------

read_gtfs <- function(
    file_name,
    nrows = 20
) {
  
  entry <- find_entry(file_name)
  
  if (is.na(entry)) return(NULL)
  
  connection <- unz(
    gtfs_zip,
    filename = entry,
    open = "r"
  )
  
  on.exit(close(connection), add = TRUE)
  
  utils::read.csv(
    connection,
    nrows = nrows,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    fileEncoding = "UTF-8"
  )
}

samples <- list(
  agency = read_gtfs("agency.txt", 10),
  stops = read_gtfs("stops.txt", 100),
  routes = read_gtfs("routes.txt", 100),
  trips = read_gtfs("trips.txt", 100),
  stop_times = read_gtfs("stop_times.txt", 100),
  feed_info = read_gtfs("feed_info.txt", 20)
)

cat("\nSAMPLED FILE STRUCTURE\n")

for (name in names(samples)) {
  
  value <- samples[[name]]
  
  if (is.null(value)) next
  
  cat(
    "\n", name,
    " - sampled rows: ", nrow(value),
    "\n",
    sep = ""
  )
  
  cat(
    "Fields: ",
    paste(names(value), collapse = ", "),
    "\n",
    sep = ""
  )
}

# 6. VALIDATE REQUIRED COLUMNS -------------------------------

require_columns <- function(data, columns, file_name) {
  
  missing <- setdiff(
    columns,
    names(data)
  )
  
  if (length(missing) > 0) {
    stop(
      file_name,
      " missing columns: ",
      paste(missing, collapse = ", ")
    )
  }
}

require_columns(
  samples$stops,
  c("stop_id", "stop_lat", "stop_lon"),
  "stops.txt"
)

require_columns(
  samples$routes,
  c("route_id", "route_type"),
  "routes.txt"
)

require_columns(
  samples$trips,
  c("route_id", "service_id", "trip_id"),
  "trips.txt"
)

require_columns(
  samples$stop_times,
  c("trip_id", "stop_id", "stop_sequence"),
  "stop_times.txt"
)

cat("\nPASS: Essential sampled columns are valid.\n")

# 7. CHECK A SAMPLE OF STOP COORDINATES -----------------------

stops_sample <- samples$stops

lat <- suppressWarnings(
  as.numeric(stops_sample$stop_lat)
)

lon <- suppressWarnings(
  as.numeric(stops_sample$stop_lon)
)

valid_coords <- is.finite(lat) &
  is.finite(lon) &
  lat >= -90 &
  lat <= 90 &
  lon >= -180 &
  lon <= 180

cat(
  "\nStop-coordinate sample:",
  sum(valid_coords),
  "valid out of",
  nrow(stops_sample),
  "\n"
)

# 8. CHECK SERVICE CALENDAR COVERAGE --------------------------

target_dates <- as.Date(c(
  "2027-01-12",
  "2027-01-16"
))

cat("\nPROPOSED ANALYSIS DATES\n")

print(data.frame(
  date = target_dates,
  weekday = weekdays(target_dates)
), row.names = FALSE)

calendar_entry <- find_entry("calendar.txt")

calendar_summary <- "No calendar.txt present."

if (!is.na(calendar_entry)) {
  
  calendar_size <- zip_inventory$Length[
    match(
      calendar_entry,
      zip_inventory$Name
    )
  ]
  
  # Read the full calendar if modest in size.
  # Otherwise audit a sample without loading
  # an unexpectedly large file.
  
  full_calendar <- calendar_size <= 25 * 1024^2
  
  calendar <- read_gtfs(
    "calendar.txt",
    nrows = if (full_calendar) Inf else 50000
  )
  
  require_columns(
    calendar,
    c(
      "service_id",
      "start_date",
      "end_date",
      "monday",
      "tuesday",
      "wednesday",
      "thursday",
      "friday",
      "saturday",
      "sunday"
    ),
    "calendar.txt"
  )
  
  start_dates <- as.Date(
    as.character(calendar$start_date),
    format = "%Y%m%d"
  )
  
  end_dates <- as.Date(
    as.character(calendar$end_date),
    format = "%Y%m%d"
  )
  
  valid_dates <- !is.na(start_dates) &
    !is.na(end_dates)
  
  if (any(valid_dates)) {
    
    min_date <- min(start_dates[valid_dates])
    max_date <- max(end_dates[valid_dates])
    
    calendar_summary <- paste(
      "Calendar date span:",
      min_date, "to", max_date
    )
    
    cat("\n", calendar_summary, "\n", sep = "")
    
    weekday_fields <- tolower(
      weekdays(target_dates)
    )
    
    for (i in seq_along(target_dates)) {
      
      target <- target_dates[i]
      day_field <- weekday_fields[i]
      
      possible_services <- valid_dates &
        start_dates <= target &
        end_dates >= target &
        as.character(calendar[[day_field]]) == "1"
      
      cat(
        "Date:", as.character(target),
        "| base-calendar services:",
        sum(possible_services),
        "\n"
      )
    }
  }
  
  if (!full_calendar) {
    cat(
      "WARNING: Calendar was sampled,",
      " so totals may be incomplete.\n"
    )
  }
}

if (is.na(find_entry("calendar_dates.txt"))) {
  
  cat("\nNo calendar_dates.txt found.\n")
  
} else {
  
  exceptions_sample <- read_gtfs(
    "calendar_dates.txt",
    20
  )
  
  require_columns(
    exceptions_sample,
    c("service_id", "date", "exception_type"),
    "calendar_dates.txt"
  )
  
  cat(
    "\ncalendar_dates.txt is present.",
    "Date-specific additions and cancellations",
    "must be applied in Script 10.\n"
  )
}

# 9. REPORT FEED METADATA ------------------------------------

cat("\nFEED INFORMATION\n")

if (!is.null(samples$feed_info)) {
  
  available <- intersect(
    c(
      "feed_publisher_name",
      "feed_start_date",
      "feed_end_date",
      "feed_version"
    ),
    names(samples$feed_info)
  )
  
  if (length(available) > 0) {
    print(
      samples$feed_info[, available, drop = FALSE],
      row.names = FALSE
    )
  } else {
    cat("Feed metadata has no expected columns.\n")
  }
  
} else {
  
  cat("Optional feed_info.txt is absent.\n")
}

# 10. PRODUCE A SMALL AUDIT REPORT ---------------------------

notes <- c(
  "RANDSTAD LIVING INDEX - GTFS AUDIT",
  paste("Archive:", basename(gtfs_zip)),
  paste(
    "Archive size (MB):",
    round(file.info(gtfs_zip)$size / 1024^2, 1)
  ),
  paste(
    "ZIP entries:",
    nrow(zip_inventory)
  ),
  "Essential GTFS structure: PASS",
  calendar_summary,
  "Reference weekday: 2027-01-12",
  "Reference Saturday: 2027-01-16",
  paste(
    "calendar_dates.txt present:",
    !is.na(find_entry("calendar_dates.txt"))
  ),
  paste(
    "Sampled valid stop coordinates:",
    sum(valid_coords),
    "of",
    nrow(stops_sample)
  ),
  "",
  "IMPORTANT LIMITATIONS",
  "- Calendar-date exceptions have not yet been applied.",
  "- File contents were sampled, not fully validated.",
  "- No trips, departures or service frequencies were counted.",
  "- No spatial access analysis was conducted.",
  "- No maps or figures were created."
)

writeLines(
  notes,
  "outputs/gtfs_audit_notes.txt"
)

cat("\n========================================\n")
cat("GTFS AUDIT FINISHED\n")
cat("========================================\n")

cat(
  "\nSaved:\n",
  "outputs/gtfs_structure_audit.csv\n",
  "outputs/gtfs_audit_notes.txt\n"
)

cat(
  "\nNo plots generated.",
  "\nExisting Randstad figures unchanged.\n"
)
