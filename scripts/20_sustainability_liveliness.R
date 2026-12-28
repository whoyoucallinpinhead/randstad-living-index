
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 20 — SUSTAINABILITY + LIVELINESS
#
# Creates data-entry templates if official datasets
# have not yet been collected.
#
# NEVER substitutes invented values.
# NEVER overwrites existing GIS/R figures.
#
# Output folder: outputs/final_categories/
# ============================================================

options(scipen = 999, width = 160)

out <- "outputs/final_categories"
dir.create(out, recursive = TRUE, showWarnings = FALSE)

cities <- c(
  "Delft", "Den Haag", "Leiden",
  "Rotterdam", "Utrecht", "Amsterdam"
)

ranked_cities <- setdiff(cities, "Amsterdam")

# ------------------------------------------------------------
# 1. HELPERS
# ------------------------------------------------------------

read_required <- function(path, columns) {
  if (!file.exists(path)) {
    stop("Missing file: ", path)
  }
  
  x <- read.csv(
    path,
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
  
  missing <- setdiff(columns, names(x))
  
  if (length(missing)) {
    stop(
      "Missing columns in ", path, ": ",
      paste(missing, collapse = ", ")
    )
  }
  
  if (!setequal(x$city, cities) ||
      anyDuplicated(x$city) ||
      nrow(x) != 6) {
    stop(
      "Expected exactly six unique study cities in ",
      path
    )
  }
  
  x
}

check_values <- function(x, fields, dataset) {
  for (field in fields) {
    if (!is.numeric(x[[field]]) ||
        any(!is.finite(x[[field]]))) {
      stop(
        dataset, ": missing or nonnumeric ", field
      )
    }
  }
}

check_sources <- function(x, fields, dataset) {
  for (field in fields) {
    if (anyNA(x[[field]]) ||
        any(!nzchar(trimws(as.character(
          x[[field]]
        ))))) {
      stop(
        dataset, ": missing source metadata: ",
        field
      )
    }
  }
}

rank_five <- function(values, direction) {
  if (length(values) != 5 ||
      any(!is.finite(values))) {
    stop("Ranking requires five finite values.")
  }
  
  if (direction == "lower") {
    rank(values, ties.method = "average")
  } else {
    rank(-values, ties.method = "average")
  }
}

# ------------------------------------------------------------
# 2. CREATE EMPTY DATA TEMPLATES
# ------------------------------------------------------------

sustain_path <- file.path(
  out, "20_sustainability_source_data.csv"
)

venue_path <- file.path(
  out, "20_liveliness_venue_source_data.csv"
)

if (!file.exists(sustain_path)) {
  
  template <- data.frame(
    city = cities,
    no2_ug_m3 = NA_real_,
    pm25_ug_m3 = NA_real_,
    green_access_pct = NA_real_,
    no2_year = NA_integer_,
    pm25_year = NA_integer_,
    green_year = NA_integer_,
    no2_source_url = "",
    pm25_source_url = "",
    green_source_url = "",
    stringsAsFactors = FALSE
  )
  
  write.csv(
    template, sustain_path, row.names = FALSE,
    na = ""
  )
  
  cat("Created sustainability template:\n")
  cat(sustain_path, "\n")
}

if (!file.exists(venue_path)) {
  
  template <- data.frame(
    city = cities,
    venues_per_10000 = NA_real_,
    venue_year = NA_integer_,
    venue_source_url = "",
    venue_definition = "",
    stringsAsFactors = FALSE
  )
  
  write.csv(
    template, venue_path, row.names = FALSE,
    na = ""
  )
  
  cat("Created liveliness template:\n")
  cat(venue_path, "\n")
}

# ------------------------------------------------------------
# 3. CHECK WHETHER SOURCE DATA ARE READY
# ------------------------------------------------------------

sustain <- read_required(
  sustain_path,
  c(
    "city", "no2_ug_m3", "pm25_ug_m3",
    "green_access_pct", "no2_year",
    "pm25_year", "green_year",
    "no2_source_url", "pm25_source_url",
    "green_source_url"
  )
)

venues <- read_required(
  venue_path,
  c(
    "city", "venues_per_10000",
    "venue_year", "venue_source_url",
    "venue_definition"
  )
)

sustain_fields <- c(
  "no2_ug_m3", "pm25_ug_m3",
  "green_access_pct"
)

venue_fields <- "venues_per_10000"

sustain_ready <- all(vapply(
  sustain[sustain_fields],
  function(x) is.numeric(x) &&
    all(is.finite(x)),
  logical(1)
))

venue_ready <- is.numeric(
  venues$venues_per_10000
) && all(is.finite(venues$venues_per_10000))

if (!sustain_ready || !venue_ready) {
  
  cat("\n========================================\n")
  cat("SCRIPT 20: SOURCE DATA STILL REQUIRED\n")
  cat("========================================\n")
  
  if (!sustain_ready) {
    cat("\nSustainability measurements missing.\n")
  }
  
  if (!venue_ready) {
    cat("\nLiveliness venue measurements missing.\n")
  }
  
  cat(
    "\nFill the two CSV templates using",
    " verified comparable data.\n"
  )
  
  cat(
    "Do not guess values or mix incompatible",
    " indicator definitions.\n"
  )
  
  cat(
    "\nNo category scores have been generated.\n"
  )
  
} else {
  
  # ----------------------------------------------------------
  # 4. VALIDATE ENVIRONMENTAL DATA
  # ----------------------------------------------------------
  
  check_values(
    sustain, sustain_fields, "Sustainability"
  )
  
  check_values(
    venues, venue_fields, "Liveliness"
  )
  
  check_values(
    sustain,
    c("no2_year", "pm25_year", "green_year"),
    "Sustainability years"
  )
  
  check_values(
    venues, "venue_year", "Venue year"
  )
  
  check_sources(
    sustain,
    c(
      "no2_source_url",
      "pm25_source_url",
      "green_source_url"
    ),
    "Sustainability"
  )
  
  check_sources(
    venues,
    c("venue_source_url", "venue_definition"),
    "Liveliness"
  )
  
  if (any(
    sustain$no2_ug_m3 < 0 |
    sustain$pm25_ug_m3 < 0 |
    sustain$green_access_pct < 0 |
    sustain$green_access_pct > 100 |
    venues$venues_per_10000 < 0
  )) {
    stop("Invalid environmental or venue values.")
  }
  
  # All cities must use the same year per indicator.
  year_fields <- c(
    "no2_year", "pm25_year",
    "green_year"
  )
  
  for (field in year_fields) {
    if (length(unique(sustain[[field]])) != 1) {
      stop("Inconsistent reporting year: ", field)
    }
  }
  
  if (length(unique(venues$venue_year)) != 1) {
    stop("Venue reporting years differ.")
  }
  
  if (length(unique(
    venues$venue_definition
  )) != 1) {
    stop(
      "Venue definitions must match across cities."
    )
  }
  
  # ----------------------------------------------------------
  # 5. SUSTAINABILITY RANKS
  # ----------------------------------------------------------
  
  s <- sustain[
    match(ranked_cities, sustain$city),
  ]
  
  s$no2_rank <- rank_five(
    s$no2_ug_m3, "lower"
  )
  
  s$pm25_rank <- rank_five(
    s$pm25_ug_m3, "lower"
  )
  
  s$green_rank <- rank_five(
    s$green_access_pct, "higher"
  )
  
  # Equal weight per environmental indicator.
  s$mean_indicator_rank <- rowMeans(
    s[c("no2_rank", "pm25_rank", "green_rank")]
  )
  
  # Deterministic ordering.
  # Equal primary results resolved by:
  # green rank, NO2 rank, PM2.5 rank, city name.
  s <- s[
    order(
      s$mean_indicator_rank,
      s$green_rank,
      s$no2_rank,
      s$pm25_rank,
      s$city
    ),
  ]
  
  s$sustainability_rank <- seq_len(nrow(s))
  
  write.csv(
    s,
    file.path(
      out, "20_sustainability_ranking.csv"
    ),
    row.names = FALSE
  )
  
  # ----------------------------------------------------------
  # 6. LIVELINESS RANKS
  # ----------------------------------------------------------
  
  # Retain the six-indicator CBS social/cultural
  # accessibility category from Script 16.
  #
  # Combine:
  # 50% existing social/cultural accessibility rank
  # 50% venue availability per 10,000 residents
  #
  # These are analytical weights, not official
  # livability standards.
  
  category_path <- paste0(
    "outputs/scoreboard/",
    "16_category_rank_details.csv"
  )
  
  old <- read.csv(
    category_path,
    stringsAsFactors = FALSE
  )
  
  social <- old[
    old$category == "Liveliness",
    c("city", "average_indicator_rank")
  ]
  
  if (!setequal(social$city, ranked_cities) ||
      anyDuplicated(social$city)) {
    stop("Existing social-access data incomplete.")
  }
  
  v <- venues[
    match(ranked_cities, venues$city),
  ]
  
  v$social_access_rank <- rank_five(
    social$average_indicator_rank[
      match(v$city, social$city)
    ],
    "lower"
  )
  
  v$venue_availability_rank <- rank_five(
    v$venues_per_10000,
    "higher"
  )
  
  v$combined_rank_score <- (
    0.5 * v$social_access_rank +
      0.5 * v$venue_availability_rank
  )
  
  v <- v[
    order(
      v$combined_rank_score,
      v$venue_availability_rank,
      v$social_access_rank,
      v$city
    ),
  ]
  
  v$liveliness_rank <- seq_len(nrow(v))
  
  write.csv(
    v,
    file.path(
      out, "20_liveliness_ranking.csv"
    ),
    row.names = FALSE
  )
  
  # ----------------------------------------------------------
  # 7. EXPORT METHODOLOGY
  # ----------------------------------------------------------
  
  notes <- c(
    "RANDSTAD LIVING INDEX — SCRIPT 20",
    "",
    "SUSTAINABILITY",
    "NO2: annual concentration, lower is better.",
    "PM2.5: annual concentration, lower is better.",
    "Green access: percent, higher is better.",
    "All three indicators equally weighted.",
    "",
    "Green access must use one consistent",
    "definition and geography across cities.",
    "Environmental measurements should represent",
    "residential exposure or residential access.",
    "Do not use land-area averages dominated by",
    "uninhabited industrial or port land.",
    "",
    "LIVELINESS",
    "50% CBS social/cultural proximity rank.",
    "50% venue availability per 10,000 residents.",
    "Venue types and data coverage must match.",
    "No direct opening-hours measure is included.",
    "",
    "RANKS",
    "Five cities ranked 1 through 5.",
    "Amsterdam remains an unscored benchmark.",
    "All category ranks are relative comparisons.",
    "Tiebreakers are deterministic conventions.",
    "",
    "IMPORTANT",
    "Input data must be independently sourced.",
    "Sources and reporting years are recorded.",
    "No data are generated or imputed."
  )
  
  writeLines(
    notes,
    file.path(
      out, "20_category_methodology.txt"
    )
  )
  
  cat("\n=== SUSTAINABILITY ===\n")
  print(
    s[c("city", "sustainability_rank")],
    row.names = FALSE
  )
  
  cat("\n=== LIVELINESS ===\n")
  print(
    v[c("city", "liveliness_rank")],
    row.names = FALSE
  )
  
  cat("\nSCRIPT 20 COMPLETE.\n")
}
