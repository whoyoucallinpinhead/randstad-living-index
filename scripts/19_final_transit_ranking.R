
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 19 — TRANSIT RANKING + VISUALIZATION
#
# Cities: Delft, Den Haag, Leiden, Rotterdam, Utrecht
# Amsterdam: unranked benchmark
#
# Inputs:
#   data/processed/gtfs_stop_frequency_2027.csv
#   data/processed/randstad_buurten_2024.gpkg
#   data/processed/randstad_gemeenten_2024.gpkg
#
# Outputs:
#   outputs/transit_final/19_*.csv
#   outputs/transit_final/19_transit_ranking.png
#   outputs/transit_final/19_transit_ranking.pdf
#
# Does not overwrite any existing GIS maps or plots.
# ============================================================

library(sf)
library(ggplot2)

options(scipen = 999, width = 160)

out_dir <- "outputs/transit_final"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

gtfs_path <- "data/processed/gtfs_stop_frequency_2027.csv"
buurt_path <- "data/processed/randstad_buurten_2024.gpkg"
city_path <- "data/processed/randstad_gemeenten_2024.gpkg"

for (f in c(gtfs_path, buurt_path, city_path)) {
  if (!file.exists(f)) stop("Missing file: ", f)
}

cities <- c(
  "Delft", "Den Haag", "Leiden",
  "Rotterdam", "Utrecht"
)

city_lookup <- c(
  GM0503 = "Delft",
  GM0518 = "Den Haag",
  GM0546 = "Leiden",
  GM0599 = "Rotterdam",
  GM0344 = "Utrecht",
  GM0363 = "Amsterdam"
)

periods <- c(
  "weekday_morning_per_hour",
  "weekday_evening_per_hour",
  "saturday_midday_per_hour"
)

# Methodological parameters.
# 500 m = straight-line neighborhood-point threshold.
# 4 departures/hour = indicative frequent service.
#
# These are explicit analytical choices, not
# externally validated accessibility standards.

distance_limit_m <- 500
frequent_service_per_hour <- 4

cat("\n============================================\n")
cat("SCRIPT 19 — FINAL TRANSIT ANALYSIS\n")
cat("============================================\n")

# ------------------------------------------------------------
# 1. LOAD AND VALIDATE DATA
# ------------------------------------------------------------

stops <- read.csv(
  gtfs_path,
  stringsAsFactors = FALSE,
  check.names = FALSE
)

b <- st_read(buurt_path, quiet = TRUE)
g <- st_read(city_path, quiet = TRUE)

required <- c("lat", "lon", periods)

if (!all(required %in% names(stops))) {
  stop(
    "Missing GTFS columns: ",
    paste(setdiff(required, names(stops)),
          collapse = ", ")
  )
}

if (!all(c("gemeentecode", "aantal_inwoners") %in%
         names(b))) {
  stop("Neighborhood population fields missing.")
}

if (!all(c("gemeentecode", "aantal_inwoners") %in%
         names(g))) {
  stop("Municipality population fields missing.")
}

if (!setequal(
  as.character(g$gemeentecode),
  names(city_lookup)
)) {
  stop("Unexpected municipality coverage.")
}

for (nm in required) {
  stops[[nm]] <- suppressWarnings(
    as.numeric(stops[[nm]])
  )
}

if (any(!is.finite(as.matrix(stops[required])))) {
  stop("Missing or invalid GTFS numeric values.")
}

if (any(as.matrix(stops[periods]) < 0)) {
  stop("Negative departure frequency detected.")
}

if (any(
  stops$lat < 50 | stops$lat > 54 |
  stops$lon < 3 | stops$lon > 8
)) {
  stop("Unexpected GTFS coordinates.")
}

if ("stop_id" %in% names(stops)) {
  if (anyDuplicated(stops$stop_id)) {
    stop("Duplicate GTFS stop IDs: review first.")
  }
}

# ------------------------------------------------------------
# 2. PREPARE SPATIAL DATA
# ------------------------------------------------------------

b <- st_transform(b, 28992)
g <- st_transform(g, 28992)

stops_sf <- st_as_sf(
  stops,
  coords = c("lon", "lat"),
  crs = 4326,
  remove = FALSE
)

stops_sf <- st_transform(stops_sf, 28992)

# Municipal stop assignment.
# Stops outside the six cities remain in stops_sf
# for cross-boundary accessibility calculations.

joined <- st_join(
  stops_sf,
  g["gemeentecode"],
  join = st_covered_by,
  left = TRUE
)

if (nrow(joined) != nrow(stops_sf)) {
  stop("Unexpected duplicate municipal assignments.")
}

joined$city <- unname(
  city_lookup[as.character(joined$gemeentecode)]
)

# ------------------------------------------------------------
# 3. POPULATION AND NEIGHBORHOOD POINTS
# ------------------------------------------------------------

municipal_pop <- data.frame(
  city = unname(
    city_lookup[as.character(g$gemeentecode)]
  ),
  population = as.numeric(g$aantal_inwoners),
  stringsAsFactors = FALSE
)

missing_codes <- c(
  -99997, -99995, -99991,
  99997, 99995, 99991
)

b$population <- as.numeric(b$aantal_inwoners)

valid_b <- (
  is.finite(b$population) &
    b$population > 0 &
    !(b$population %in% missing_codes)
)

b_res <- b[valid_b, ]

if (any(!is.finite(municipal_pop$population)) ||
    any(municipal_pop$population <= 0)) {
  stop("Invalid municipal population.")
}

# Use geometry-only points to avoid sf's
# attribute-constant warning.
points <- st_point_on_surface(
  st_geometry(b_res)
)

points <- st_sf(
  gemeentecode = as.character(b_res$gemeentecode),
  population = b_res$population,
  geometry = points
)

# ------------------------------------------------------------
# 4. COVERAGE AT SERVICE THRESHOLDS
# ------------------------------------------------------------

# Calculate both:
#   Any service (>0 departures/hour)
#   Frequent service (>=4 departures/hour)
#
# For each period, every populated neighborhood
# is represented by one point.
#
# All regional stops are eligible, including stops
# just outside the municipality boundary.

coverage_rows <- list()

for (period in periods) {
  
  for (threshold_name in c("any", "frequent")) {
    
    active <- if (threshold_name == "any") {
      stops_sf[stops_sf[[period]] > 0, ]
    } else {
      stops_sf[
        stops_sf[[period]] >= frequent_service_per_hour,
      ]
    }
    
    if (nrow(active) == 0) {
      stop("No active stops: ", period,
           " / ", threshold_name)
    }
    
    nearest <- st_nearest_feature(points, active)
    
    distance_m <- as.numeric(
      st_distance(
        points,
        active[nearest, ],
        by_element = TRUE
      )
    )
    
    for (code in names(city_lookup)) {
      
      idx <- which(points$gemeentecode == code)
      
      if (length(idx) == 0) {
        stop("No populated neighborhoods: ", code)
      }
      
      residents <- points$population[idx]
      
      covered <- distance_m[idx] <= distance_limit_m
      
      coverage_rows[[length(coverage_rows) + 1]] <-
        data.frame(
          city = unname(city_lookup[code]),
          period = period,
          service_threshold = threshold_name,
          coverage_500m_pct =
            100 * sum(residents[covered]) /
            sum(residents),
          mean_distance_m =
            weighted.mean(
              distance_m[idx],
              residents
            ),
          populated_neighborhoods = length(idx),
          neighborhood_population = sum(residents),
          stringsAsFactors = FALSE
        )
    }
  }
}

coverage <- do.call(rbind, coverage_rows)

# ------------------------------------------------------------
# 5. MUNICIPAL SERVICE INTENSITY
# ------------------------------------------------------------

# Sum stop-level departures per hour within each city.
#
# This is NOT the number of distinct vehicle trips.
# A bus/tram serving several stops contributes
# departures at each of those stops.
#
# Normalize by residents to avoid simply rewarding
# the largest municipality.

service_rows <- list()

for (ct in unname(city_lookup)) {
  
  city_stops <- joined[
    !is.na(joined$city) & joined$city == ct,
  ]
  
  population <- municipal_pop$population[
    municipal_pop$city == ct
  ]
  
  for (period in periods) {
    
    departures <- sum(city_stops[[period]])
    
    service_rows[[length(service_rows) + 1]] <-
      data.frame(
        city = ct,
        period = period,
        population = population,
        stops = nrow(city_stops),
        departures_per_hour = departures,
        departures_per_hour_per_1000 =
          1000 * departures / population,
        stringsAsFactors = FALSE
      )
  }
}

service <- do.call(rbind, service_rows)

# ------------------------------------------------------------
# 6. BUILD MUNICIPAL INDICATOR TABLE
# ------------------------------------------------------------

all_city_names <- c(cities, "Amsterdam")

summary <- data.frame(
  city = all_city_names,
  stringsAsFactors = FALSE
)

get_service <- function(ct, period) {
  x <- service$departures_per_hour_per_1000[
    service$city == ct &
      service$period == period
  ]
  if (length(x) != 1) stop("Service lookup failed.")
  x
}

get_coverage <- function(ct, period, threshold) {
  x <- coverage$coverage_500m_pct[
    coverage$city == ct &
      coverage$period == period &
      coverage$service_threshold == threshold
  ]
  if (length(x) != 1) stop("Coverage lookup failed.")
  x
}

for (i in seq_len(nrow(summary))) {
  
  ct <- summary$city[i]
  
  summary$weekday_service_per_1000[i] <-
    get_service(ct, periods[1])
  
  summary$evening_service_per_1000[i] <-
    get_service(ct, periods[2])
  
  summary$saturday_service_per_1000[i] <-
    get_service(ct, periods[3])
  
  summary$weekday_frequent_coverage_pct[i] <-
    get_coverage(ct, periods[1], "frequent")
  
  summary$evening_frequent_coverage_pct[i] <-
    get_coverage(ct, periods[2], "frequent")
  
  summary$saturday_frequent_coverage_pct[i] <-
    get_coverage(ct, periods[3], "frequent")
  
  summary$weekday_any_coverage_pct[i] <-
    get_coverage(ct, periods[1], "any")
}

# ------------------------------------------------------------
# 7. THREE TRANSIT DIMENSIONS
# ------------------------------------------------------------

# Dimension A: Accessibility
# Mean of frequent-stop coverage across three periods.
#
# Dimension B: Service intensity
# Mean stop-level departures per hour per 1,000
# residents across three periods.
#
# Dimension C: Off-peak availability
# Mean evening and Saturday frequent-stop coverage.
#
# Note: C overlaps conceptually with A.
# Therefore we also run sensitivity scenarios
# that omit C and change the weights.

summary$accessibility <- rowMeans(
  summary[c(
    "weekday_frequent_coverage_pct",
    "evening_frequent_coverage_pct",
    "saturday_frequent_coverage_pct"
  )]
)

summary$service_intensity <- rowMeans(
  summary[c(
    "weekday_service_per_1000",
    "evening_service_per_1000",
    "saturday_service_per_1000"
  )]
)

summary$offpeak_availability <- rowMeans(
  summary[c(
    "evening_frequent_coverage_pct",
    "saturday_frequent_coverage_pct"
  )]
)

# ------------------------------------------------------------
# 8. RANK FIVE CITIES
# ------------------------------------------------------------

ranked <- summary[
  summary$city %in% cities,
]

# All three dimensions are higher-is-better.
# Average ties are allowed at the indicator stage.

ranked$access_rank <- rank(
  -ranked$accessibility,
  ties.method = "average"
)

ranked$service_rank <- rank(
  -ranked$service_intensity,
  ties.method = "average"
)

ranked$offpeak_rank <- rank(
  -ranked$offpeak_availability,
  ties.method = "average"
)

# Primary scenario:
# 40% accessibility
# 40% service intensity
# 20% off-peak availability
#
# These weights are explicitly subjective.
# They are not claimed to be official standards.

ranked$weighted_rank <- (
  0.40 * ranked$access_rank +
    0.40 * ranked$service_rank +
    0.20 * ranked$offpeak_rank
)

# Deterministic tiebreak:
# 1. Lower weighted rank
# 2. Better accessibility rank
# 3. Better service rank
# 4. City name (only if otherwise identical)

ranked <- ranked[
  order(
    ranked$weighted_rank,
    ranked$access_rank,
    ranked$service_rank,
    ranked$city
  ),
]

ranked$transit_rank <- seq_len(nrow(ranked))
rownames(ranked) <- NULL

# ------------------------------------------------------------
# 9. SENSITIVITY ANALYSIS
# ------------------------------------------------------------

# Alternative weights:
# Balanced:          40 / 40 / 20
# Accessibility:     60 / 30 / 10
# Frequency:         30 / 60 / 10
# Two dimensions:    50 / 50 /  0
# Equal dimensions:  33 / 33 / 33

scenarios <- data.frame(
  scenario = c(
    "Balanced",
    "Accessibility emphasis",
    "Frequency emphasis",
    "Two dimensions",
    "Equal dimensions"
  ),
  access_weight = c(.40, .60, .30, .50, 1/3),
  service_weight = c(.40, .30, .60, .50, 1/3),
  offpeak_weight = c(.20, .10, .10, 0, 1/3),
  stringsAsFactors = FALSE
)

sensitivity_rows <- list()

for (i in seq_len(nrow(scenarios))) {
  
  sc <- scenarios[i, ]
  
  score <- (
    sc$access_weight * ranked$access_rank +
      sc$service_weight * ranked$service_rank +
      sc$offpeak_weight * ranked$offpeak_rank
  )
  
  ordering <- order(
    score,
    ranked$access_rank,
    ranked$service_rank,
    ranked$city
  )
  
  scenario_rank <- integer(nrow(ranked))
  scenario_rank[ordering] <- seq_len(nrow(ranked))
  
  sensitivity_rows[[i]] <- data.frame(
    scenario = sc$scenario,
    city = ranked$city,
    rank = scenario_rank,
    weighted_rank = score,
    stringsAsFactors = FALSE
  )
}

sensitivity <- do.call(rbind, sensitivity_rows)

stability <- aggregate(
  rank ~ city,
  data = sensitivity,
  FUN = function(x) paste(
    min(x), max(x), sep = "-"
  )
)

names(stability)[2] <- "rank_range"

ranked$rank_range <- stability$rank_range[
  match(ranked$city, stability$city)
]

# ------------------------------------------------------------
# 10. EXPORT DATA
# ------------------------------------------------------------

write.csv(
  coverage,
  file.path(out_dir, "19_service_threshold_coverage.csv"),
  row.names = FALSE
)

write.csv(
  service,
  file.path(out_dir, "19_service_intensity.csv"),
  row.names = FALSE
)

write.csv(
  summary,
  file.path(out_dir, "19_all_city_transit_indicators.csv"),
  row.names = FALSE
)

write.csv(
  ranked,
  file.path(out_dir, "19_final_transit_ranking.csv"),
  row.names = FALSE
)

write.csv(
  sensitivity,
  file.path(out_dir, "19_transit_sensitivity.csv"),
  row.names = FALSE
)

# ------------------------------------------------------------
# 11. CREATE FINAL TRANSIT CHART
# ------------------------------------------------------------

# The chart intentionally displays all three dimensions:
# coverage as dots, service intensity as a numeric column,
# and the weighted composite position as a separate column.
# Percentage labels sit ABOVE their dots, not on the lines.
# No ggplot legend is required (compatible with ggplot2 4.0.x).

plot_data <- ranked
plot_data$city_label <- factor(
  plot_data$city,
  levels = rev(plot_data$city)
)
plot_data$coverage_label <- sprintf("%.1f%%", plot_data$accessibility)
plot_data$service_label <- sprintf("%.2f", plot_data$service_intensity)
plot_data$rank_label <- paste0("#", plot_data$transit_rank)

p <- ggplot(plot_data, aes(x = accessibility, y = city_label)) +
  geom_segment(
    aes(x = 0, xend = accessibility, yend = city_label),
    linewidth = 1.0,
    color = "#DAE5E9"
  ) +
  geom_point(size = 4.0, color = "#287D91") +
  geom_text(
    aes(label = coverage_label),
    nudge_y = 0.28,
    hjust = 0.5,
    vjust = 0,
    size = 3.9,
    fontface = "bold",
    color = "#263A44"
  ) +
  geom_text(
    aes(y = city_label, label = service_label),
    x = 113,
    inherit.aes = FALSE,
    size = 4.0,
    fontface = "bold",
    color = "#287D91"
  ) +
  geom_text(
    aes(y = city_label, label = rank_label),
    x = 137,
    inherit.aes = FALSE,
    size = 4.2,
    fontface = "bold",
    color = "#263A44"
  ) +
  annotate(
    "text", x = 113, y = 5.7,
    label = "SERVICE RATE\nper 1,000",
    fontface = "bold", size = 3.1, lineheight = 0.95,
    color = "#63727A"
  ) +
  annotate(
    "text", x = 137, y = 5.7,
    label = "OVERALL\nTRANSIT RANK",
    fontface = "bold", size = 3.1, lineheight = 0.95,
    color = "#63727A"
  ) +
  scale_x_continuous(
    limits = c(0, 153),
    breaks = seq(0, 100, 20),
    labels = function(x) paste0(x, "%"),
    expand = expansion(mult = c(0, 0))
  ) +
  scale_y_discrete(expand = expansion(add = c(0.45, 0.85))) +
  labs(
    title = "Public transport across the Randstad",
    subtitle = paste(
      "Frequent-stop accessibility and scheduled service |",
      "Five ranked cities | GTFS 2027"
    ),
    x = "Residents within 500 m of frequent transit stops (%)",
    y = NULL,
    caption = paste0(
      "SERVICE RATE: scheduled stop-level departures/hour per 1,000 residents; higher = more service.\n",
      "OVERALL RANK: 40% coverage + 40% service + 20% off-peak (indicator ranks).\n",
      "Frequent stop: at least 4 departures/hour. Coverage averages three sampled periods.\n",
      "Method: population-weighted neighborhood points; 500 m straight-line distances, not walking routes.\n",
      "Sources: GTFS 2027 and CBS 2024. Amsterdam is an unscored benchmark."
    )
  ) +
  coord_cartesian(clip = "off") +
  theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold", size = 19, color = "#263A44"),
    plot.subtitle = element_text(color = "grey40", size = 10.5),
    plot.caption = element_text(size = 8.6, color = "grey40", hjust = 0,
                                lineheight = 1.55, margin = margin(t = 17)),
    axis.title.x = element_text(size = 10.5, margin = margin(t = 13, b = 5)),
    axis.text.y = element_text(face = "bold", size = 11, color = "#263A44"),
    axis.text.x = element_text(size = 9, color = "#63727A"),
    panel.grid.major.y = element_blank(),
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_line(color = "#E8EEF0"),
    legend.position = "none",
    plot.margin = margin(24, 38, 25, 24)
  )

# Preserve Script 19's existing output filenames.
# Also produce clean publication versions matching the user's
# current transit figure filenames.
for (filename in c("19_transit_ranking.png", "19_public_transport_clean.png")) {
  ggsave(file.path(out_dir, filename), plot = p,
         width = 14.5, height = 8.5, dpi = 300, bg = "white")
}
for (filename in c("19_transit_ranking.pdf", "19_public_transport_clean.pdf")) {
  ggsave(file.path(out_dir, filename), plot = p,
         width = 14.5, height = 8.5, bg = "white")
}

print(p)

# ------------------------------------------------------------
# 12. METHODOLOGY DOCUMENTATION
# ------------------------------------------------------------

methodology <- c(
  "RANDSTAD LIVING INDEX — TRANSIT ANALYSIS",
  "",
  "DATA",
  "GTFS scheduled stop-level frequency, 2027.",
  "CBS municipality and neighborhood geography, 2024.",
  "",
  "POPULATION",
  "Municipal service intensity divided by population.",
  "Neighborhood access weighted by residential population.",
  "Zero-population neighborhoods excluded.",
  "Regional stops outside municipal boundaries included",
  "in resident accessibility calculations.",
  "",
  "ACCESSIBILITY",
  "Neighborhood point-on-surface approximation.",
  "Straight-line distance threshold: 500 m.",
  "Frequent stop threshold: >=4 departures per hour.",
  "This does not measure exact household walking access.",
  "",
  "TRANSIT DIMENSIONS",
  "Accessibility: mean frequent-stop coverage across",
  "weekday morning, weekday evening, Saturday midday.",
  "Service intensity: mean stop-level departure rates",
  "per hour per 1,000 residents across three periods.",
  "Off-peak: mean evening/Saturday frequent coverage.",
  "",
  "RANKING",
  "Rank five municipalities within each dimension.",
  "Higher raw values are considered better.",
  "Weighted ranks: 40% access, 40% intensity,",
  "20% off-peak.",
  "Lower weighted rank wins.",
  "Ties: accessibility, service, alphabetical fallback.",
  "Amsterdam is an unscored benchmark.",
  "",
  "LIMITATIONS",
  "Weights and thresholds are analytical choices.",
  "Off-peak overlaps with the access dimension.",
  "Stop-level departures are not distinct trips.",
  "Multiple stops on one route are counted.",
  "Stop frequency does not measure destinations",
  "reachable, capacity, reliability, or travel time.",
  "GTFS service year differs from population year.",
  "Results are conditional on feed coverage and modes.",
  "Check all five sensitivity scenarios.",
  "",
  "OUTPUT",
  "Final transit ranking is final for this defined",
  "methodology, subject to diagnostic review."
)

writeLines(
  methodology,
  file.path(out_dir, "19_transit_methodology.txt")
)

# ------------------------------------------------------------
# 13. PRINT FINAL RESULTS
# ------------------------------------------------------------

cat("\n=== TRANSIT RANKING ===\n")

print(
  ranked[c(
    "transit_rank",
    "city",
    "accessibility",
    "service_intensity",
    "offpeak_availability",
    "weighted_rank",
    "rank_range"
  )],
  row.names = FALSE
)

cat("\n=== SENSITIVITY ===\n")

print(
  sensitivity[
    order(sensitivity$scenario, sensitivity$rank),
  ],
  row.names = FALSE
)

cat("\n============================================\n")
cat("SCRIPT 19 COMPLETE\n")
cat("============================================\n")

cat("\nOutputs saved to:\n")
cat(normalizePath(out_dir), "\n")

cat("\nNo previous GIS maps or R plots overwritten.\n")
