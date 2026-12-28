
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 18 — GTFS TRANSIT SERVICE AUDIT (CORRECTED)
#
# Uses actual GTFS columns: lat, lon
#
# Inputs:
#   data/processed/gtfs_stop_frequency_2027.csv
#   data/processed/randstad_buurten_2024.gpkg
#   data/processed/randstad_gemeenten_2024.gpkg
#
# Outputs:
#   outputs/transit_audit/18_*.csv
#
# Does NOT overwrite existing maps, plots, or rankings.
# ============================================================

library(sf)

options(scipen = 999, width = 160)

out_dir <- "outputs/transit_audit"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

gtfs_file <- "data/processed/gtfs_stop_frequency_2027.csv"
buurt_file <- "data/processed/randstad_buurten_2024.gpkg"
city_file <- "data/processed/randstad_gemeenten_2024.gpkg"

for (f in c(gtfs_file, buurt_file, city_file)) {
  if (!file.exists(f)) stop("Missing input: ", f)
}

cat("\n=== SCRIPT 18: TRANSIT SERVICE AUDIT ===\n")

# ------------------------------------------------------------
# 1. LOAD DATA
# ------------------------------------------------------------

stops <- read.csv(
  gtfs_file,
  stringsAsFactors = FALSE,
  check.names = FALSE
)

b <- st_read(buurt_file, quiet = TRUE)
g <- st_read(city_file, quiet = TRUE)

cat("GTFS rows:", nrow(stops), "\n")
cat("Neighborhoods:", nrow(b), "\n")
cat("Municipalities:", nrow(g), "\n")

# ------------------------------------------------------------
# 2. VERIFY REQUIRED COLUMNS
# ------------------------------------------------------------

required_gtfs <- c(
  "lat",
  "lon",
  "weekday_morning_per_hour",
  "weekday_evening_per_hour",
  "saturday_midday_per_hour"
)

required_geo <- c(
  "gemeentecode",
  "aantal_inwoners"
)

missing_gtfs <- setdiff(required_gtfs, names(stops))

if (length(missing_gtfs) > 0) {
  stop(
    "Missing GTFS columns: ",
    paste(missing_gtfs, collapse = ", ")
  )
}

if (!all(required_geo %in% names(b))) {
  stop("Neighborhood population/code fields missing.")
}

if (!all(required_geo %in% names(g))) {
  stop("Municipality population/code fields missing.")
}

city_lookup <- c(
  GM0503 = "Delft",
  GM0518 = "Den Haag",
  GM0546 = "Leiden",
  GM0599 = "Rotterdam",
  GM0344 = "Utrecht",
  GM0363 = "Amsterdam"
)

if (!setequal(
  as.character(g$gemeentecode),
  names(city_lookup)
)) {
  stop("Municipality codes do not match study area.")
}

# ------------------------------------------------------------
# 3. CLEAN AND VALIDATE GTFS DATA
# ------------------------------------------------------------

periods <- c(
  "weekday_morning_per_hour",
  "weekday_evening_per_hour",
  "saturday_midday_per_hour"
)

numeric_fields <- c("lat", "lon", periods)

for (field in numeric_fields) {
  stops[[field]] <- suppressWarnings(
    as.numeric(stops[[field]])
  )
}

original_rows <- nrow(stops)

valid_coords <- (
  is.finite(stops$lat) &
    is.finite(stops$lon) &
    stops$lat >= 50 &
    stops$lat <= 54 &
    stops$lon >= 3 &
    stops$lon <= 8
)

stops <- stops[valid_coords, ]

cat(
  "Excluded invalid-coordinate rows:",
  original_rows - nrow(stops), "\n"
)

if (nrow(stops) == 0) {
  stop("No valid stop coordinates.")
}

if (any(!is.finite(as.matrix(stops[periods])))) {
  stop(
    "GTFS frequency columns contain missing ",
    "or non-finite values."
  )
}

if (any(as.matrix(stops[periods]) < 0)) {
  stop("Negative GTFS service frequency detected.")
}

duplicate_ids <- if ("stop_id" %in% names(stops)) {
  sum(duplicated(stops$stop_id))
} else {
  NA_integer_
}

cat("Valid GTFS rows:", nrow(stops), "\n")
cat("Duplicate stop IDs:", duplicate_ids, "\n")

# ------------------------------------------------------------
# 4. CREATE SPATIAL DATA
# ------------------------------------------------------------

g <- st_transform(g, 28992)
b <- st_transform(b, 28992)

stops_sf <- st_as_sf(
  stops,
  coords = c("lon", "lat"),
  crs = 4326,
  remove = FALSE
)

stops_sf <- st_transform(stops_sf, 28992)

# ------------------------------------------------------------
# 5. ASSIGN STOPS TO MUNICIPALITIES
# ------------------------------------------------------------

# Stops outside city boundaries are retained for
# cross-boundary resident accessibility.

city_join <- st_join(
  stops_sf,
  g["gemeentecode"],
  join = st_covered_by,
  left = TRUE
)

if (nrow(city_join) != nrow(stops_sf)) {
  stop(
    "Spatial join changed stop count. ",
    "Check overlapping municipality polygons."
  )
}

city_join$city <- unname(
  city_lookup[
    as.character(city_join$gemeentecode)
  ]
)

within_cities <- city_join[
  !is.na(city_join$city),
]

cat(
  "GTFS stops inside six municipalities:",
  nrow(within_cities), "\n"
)

# ------------------------------------------------------------
# 6. MUNICIPAL POPULATION TOTALS
# ------------------------------------------------------------

pop <- data.frame(
  gemeentecode = as.character(g$gemeentecode),
  city = unname(
    city_lookup[as.character(g$gemeentecode)]
  ),
  population = as.numeric(g$aantal_inwoners),
  stringsAsFactors = FALSE
)

if (any(!is.finite(pop$population)) ||
    any(pop$population <= 0)) {
  stop("Invalid municipal population values.")
}

# ------------------------------------------------------------
# 7. MUNICIPAL SERVICE INTENSITY
# ------------------------------------------------------------

service_rows <- list()

for (i in seq_len(nrow(pop))) {
  
  ct <- pop$city[i]
  
  x <- within_cities[
    within_cities$city == ct,
  ]
  
  for (period in periods) {
    
    total <- sum(x[[period]], na.rm = TRUE)
    active <- sum(x[[period]] > 0)
    
    service_rows[[length(service_rows) + 1]] <-
      data.frame(
        city = ct,
        period = period,
        population = pop$population[i],
        stop_records = nrow(x),
        active_stop_records = active,
        departures_per_hour = total,
        departures_per_hour_per_1000_residents =
          1000 * total / pop$population[i],
        stringsAsFactors = FALSE
      )
  }
}

service <- do.call(rbind, service_rows)

# These are stop-level scheduled departure rates.
# One vehicle can contribute at multiple stops.
# They do not represent unique journeys.

# ------------------------------------------------------------
# 8. RESIDENT-WEIGHTED STOP ACCESSIBILITY
# ------------------------------------------------------------

b$population <- as.numeric(b$aantal_inwoners)

missing_codes <- c(
  -99997, -99995, -99991,
  99997, 99995, 99991
)

valid_b <- (
  is.finite(b$population) &
    b$population > 0 &
    !(b$population %in% missing_codes)
)

b_res <- b[valid_b, ]

if (nrow(b_res) == 0) {
  stop("No populated neighborhoods found.")
}

# st_point_on_surface produces a representative
# point inside each neighborhood polygon.
# This is not an actual residential address.

representative_points <- st_point_on_surface(b_res)

coverage_rows <- list()

for (period in periods) {
  
  active_stops <- stops_sf[
    stops_sf[[period]] > 0,
  ]
  
  if (nrow(active_stops) == 0) {
    stop("No active stops for ", period)
  }
  
  # Include regional stops outside municipal
  # boundaries to avoid boundary penalties.
  
  nearest <- st_nearest_feature(
    representative_points,
    active_stops
  )
  
  distance_m <- as.numeric(
    st_distance(
      representative_points,
      active_stops[nearest, ],
      by_element = TRUE
    )
  )
  
  covered_500m <- distance_m <= 500
  
  for (ct in names(city_lookup)) {
    
    idx <- which(
      as.character(b_res$gemeentecode) == ct
    )
    
    if (length(idx) == 0) {
      stop("No populated neighborhoods: ", ct)
    }
    
    residents <- b_res$population[idx]
    
    coverage_rows[[length(coverage_rows) + 1]] <-
      data.frame(
        city = unname(city_lookup[ct]),
        period = period,
        populated_neighborhoods = length(idx),
        neighborhood_population = sum(residents),
        coverage_500m_pct =
          100 * sum(
            residents * covered_500m[idx]
          ) / sum(residents),
        mean_nearest_stop_distance_m =
          weighted.mean(
            distance_m[idx],
            w = residents
          ),
        stringsAsFactors = FALSE
      )
  }
}

coverage <- do.call(rbind, coverage_rows)

# ------------------------------------------------------------
# 9. SATURDAY / WEEKDAY SERVICE COMPARISON
# ------------------------------------------------------------

weekend <- data.frame(
  city = pop$city,
  stringsAsFactors = FALSE
)

weekend$weekday_morning_per_hour <- NA_real_
weekend$saturday_midday_per_hour <- NA_real_
weekend$saturday_to_weekday_ratio <- NA_real_

for (i in seq_len(nrow(weekend))) {
  
  ct <- weekend$city[i]
  
  morning <- service$departures_per_hour[
    service$city == ct &
      service$period == "weekday_morning_per_hour"
  ]
  
  saturday <- service$departures_per_hour[
    service$city == ct &
      service$period == "saturday_midday_per_hour"
  ]
  
  weekend$weekday_morning_per_hour[i] <- morning
  weekend$saturday_midday_per_hour[i] <- saturday
  
  weekend$saturday_to_weekday_ratio[i] <-
    if (length(morning) == 1 && morning > 0) {
      saturday / morning
    } else {
      NA_real_
    }
}

# ------------------------------------------------------------
# 10. DIAGNOSTICS
# ------------------------------------------------------------

diagnostics <- data.frame(
  check = c(
    "Original GTFS stop rows",
    "Valid-coordinate stop rows",
    "Duplicate stop IDs",
    "Stops assigned to study municipalities",
    "Populated neighborhoods",
    "Municipalities",
    "Transit coverage distance threshold (m)",
    "Transit coverage method",
    "GTFS service year",
    "CBS geography/population year"
  ),
  value = c(
    as.character(original_rows),
    as.character(nrow(stops)),
    as.character(duplicate_ids),
    as.character(nrow(within_cities)),
    as.character(nrow(b_res)),
    as.character(nrow(g)),
    "500",
    "Population-weighted neighborhood representative points",
    "2027",
    "2024"
  ),
  stringsAsFactors = FALSE
)

# ------------------------------------------------------------
# 11. EXPORT RESULTS
# ------------------------------------------------------------

write.csv(
  service,
  file.path(out_dir, "18_municipal_service.csv"),
  row.names = FALSE
)

write.csv(
  coverage,
  file.path(
    out_dir,
    "18_population_weighted_stop_access.csv"
  ),
  row.names = FALSE
)

write.csv(
  weekend,
  file.path(
    out_dir,
    "18_weekend_service_comparison.csv"
  ),
  row.names = FALSE
)

write.csv(
  diagnostics,
  file.path(out_dir, "18_diagnostics.csv"),
  row.names = FALSE
)

# ------------------------------------------------------------
# 12. CONSOLE SUMMARY
# ------------------------------------------------------------

cat("\n=== MUNICIPAL SERVICE ===\n")
print(service, row.names = FALSE)

cat("\n=== POPULATION-WEIGHTED STOP ACCESS ===\n")
print(coverage, row.names = FALSE)

cat("\n=== WEEKEND SERVICE COMPARISON ===\n")
print(weekend, row.names = FALSE)

cat("\n=== DIAGNOSTICS ===\n")
print(diagnostics, row.names = FALSE)

cat("\n============================================\n")
cat("SCRIPT 18 COMPLETE\n")
cat("============================================\n")

cat("\nFiles saved to:\n")
cat(normalizePath(out_dir), "\n")

cat("\nNo existing plots, maps, or rankings changed.\n")
