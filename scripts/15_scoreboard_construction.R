
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 15 — SCOREBOARD CONSTRUCTION
#
# Builds:
# 1. Complete city-by-indicator table
# 2. Normalized indicator scores (0–100)
# 3. Preliminary category scores
# 4. Provisional city scoreboard
# 5. Data-quality and scoring documentation
#
# Amsterdam = unscored benchmark
# Sustainability = pending
# Public transit = rail-only provisional score
#
# Does NOT change existing input datasets or maps.
# ============================================================

# ------------------------------------------------------------
# 0. SETUP
# ------------------------------------------------------------

options(scipen = 999, width = 160)

cat("\n====================================================\n")
cat("RANDSTAD LIVING INDEX — SCRIPT 15\n")
cat("SCOREBOARD CONSTRUCTION\n")
cat("====================================================\n")

input_dir <- "outputs/final datasets"
output_dir <- "outputs/scoreboard"

dir.create(
  output_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

cities <- c(
  "Delft",
  "Den Haag",
  "Leiden",
  "Rotterdam",
  "Utrecht",
  "Amsterdam"
)

ranked_cities <- cities[cities != "Amsterdam"]

# ------------------------------------------------------------
# 1. ROBUST CSV READER
# ------------------------------------------------------------

read_project_csv <- function(filename) {
  
  path <- file.path(input_dir, filename)
  
  if (!file.exists(path)) {
    stop("Required file missing: ", path)
  }
  
  first_line <- readLines(
    path,
    n = 1,
    warn = FALSE,
    encoding = "UTF-8"
  )
  
  delimiter_counts <- c(
    comma = lengths(regmatches(
      first_line,
      gregexpr(",", first_line, fixed = TRUE)
    )),
    semicolon = lengths(regmatches(
      first_line,
      gregexpr(";", first_line, fixed = TRUE)
    )),
    tab = lengths(regmatches(
      first_line,
      gregexpr("\t", first_line, fixed = TRUE)
    ))
  )
  
  delimiter <- switch(
    names(which.max(delimiter_counts)),
    comma = ",",
    semicolon = ";",
    tab = "\t"
  )
  
  decimal_mark <- if (delimiter == ";") "," else "."
  
  df <- read.table(
    path,
    header = TRUE,
    sep = delimiter,
    dec = decimal_mark,
    quote = "\"",
    comment.char = "",
    fill = TRUE,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    fileEncoding = "UTF-8-BOM"
  )
  
  cat(
    "Loaded:", filename,
    "|", nrow(df), "rows",
    "|", ncol(df), "columns",
    "| delimiter:", delimiter,
    "\n"
  )
  
  df
}

# ------------------------------------------------------------
# 2. LOAD EXISTING DATASETS
# ------------------------------------------------------------

cat("\n=== LOADING DATA ===\n")

walk <- read_project_csv("walkable_access_2024.csv")
housing <- read_project_csv("housing_affordability_2024.csv")
family <- read_project_csv("family_services_2024.csv")
rail <- read_project_csv("rail_access_2024.csv")
social <- read_project_csv("social_cultural_access_2024.csv")
cbs <- read_project_csv("cbs_2024_all_fields.csv")

# ------------------------------------------------------------
# 3. VALIDATE DATA STRUCTURE
# ------------------------------------------------------------

cat("\n=== VALIDATING INPUTS ===\n")

access_tables <- list(
  walkability = walk,
  family_services = family,
  rail = rail,
  liveliness = social
)

required_access_columns <- c(
  "city",
  "indicator",
  "estimated_km",
  "official_km",
  "coverage_pct"
)

for (name in names(access_tables)) {
  
  df <- access_tables[[name]]
  
  missing_columns <- setdiff(
    required_access_columns,
    names(df)
  )
  
  if (length(missing_columns) > 0) {
    stop(
      "Missing columns in ", name, ": ",
      paste(missing_columns, collapse = ", ")
    )
  }
  
  if (anyDuplicated(df[c("city", "indicator")])) {
    stop("Duplicate city-indicator records in ", name)
  }
  
  if (!setequal(unique(df$city), cities)) {
    stop("Unexpected city coverage in ", name)
  }
  
  cat(name, ": PASS\n")
}

required_housing_columns <- c(
  "city",
  "sale_price_eur",
  "median_disposable_income_eur",
  "price_to_income"
)

if (!all(required_housing_columns %in% names(housing))) {
  stop("Housing dataset missing required columns.")
}

if (anyDuplicated(housing$city)) {
  stop("Duplicate housing city records.")
}

if (!setequal(housing$city, cities)) {
  stop("Unexpected housing city coverage.")
}

cat("housing: PASS\n")

# ------------------------------------------------------------
# 4. BUILD MASTER INDICATOR TABLE
# ------------------------------------------------------------

cat("\n=== BUILDING INDICATOR TABLE ===\n")

make_access_table <- function(df, category, source_name) {
  
  data.frame(
    city = as.character(df$city),
    category = category,
    indicator = as.character(df$indicator),
    value = as.numeric(df$estimated_km),
    unit = "km",
    direction = "lower",
    official_value = as.numeric(df$official_km),
    coverage_pct = as.numeric(df$coverage_pct),
    source = source_name,
    stringsAsFactors = FALSE
  )
}

walk_table <- make_access_table(
  walk,
  "Walkability",
  "walkable_access_2024.csv"
)

family_table <- make_access_table(
  family,
  "Supporting: family services",
  "family_services_2024.csv"
)

rail_table <- make_access_table(
  rail,
  "Public transportation",
  "rail_access_2024.csv"
)

social_table <- make_access_table(
  social,
  "Liveliness",
  "social_cultural_access_2024.csv"
)

housing_table <- data.frame(
  city = as.character(housing$city),
  category = "Affordability",
  indicator = "House price / disposable income",
  value = as.numeric(housing$price_to_income),
  unit = "ratio",
  direction = "lower",
  official_value = NA_real_,
  coverage_pct = NA_real_,
  source = "housing_affordability_2024.csv",
  stringsAsFactors = FALSE
)

master <- rbind(
  walk_table,
  family_table,
  rail_table,
  social_table,
  housing_table
)

master$benchmark <- master$city == "Amsterdam"

master <- master[
  order(master$category, master$indicator, master$city),
]

rownames(master) <- NULL

if (any(!is.finite(master$value))) {
  stop("Non-finite indicator values detected.")
}

# ------------------------------------------------------------
# 5. REVIEW AVAILABLE INDICATORS
# ------------------------------------------------------------

cat("\n=== AVAILABLE INDICATORS ===\n")

indicator_catalog <- unique(
  master[c("category", "indicator", "unit", "source")]
)

print(indicator_catalog, row.names = FALSE)

# ------------------------------------------------------------
# 6. SELECT INDICATORS FOR PRELIMINARY SCORING
# ------------------------------------------------------------

# Walkability: all four existing daily-access indicators.
# Family services are retained as supporting evidence,
# not added automatically to avoid demographic bias.
#
# Liveliness: all six existing social/cultural indicators.
#
# Public transit: station proximity ONLY, provisionally.
# Major interchange proximity is retained as evidence
# but not included until its definition is reviewed.
#
# Affordability: existing price-to-income ratio.
#
# Sustainability: not yet scored.

walk_indicators <- unique(walk_table$indicator)
social_indicators <- unique(social_table$indicator)

rail_indicators <- "Train stations"

if (!rail_indicators %in% rail_table$indicator) {
  stop("Train stations indicator not found.")
}

master$selected <- FALSE

master$selected[
  master$category == "Walkability" &
    master$indicator %in% walk_indicators
] <- TRUE

master$selected[
  master$category == "Affordability"
] <- TRUE

master$selected[
  master$category == "Liveliness" &
    master$indicator %in% social_indicators
] <- TRUE

master$selected[
  master$category == "Public transportation" &
    master$indicator %in% rail_indicators
] <- TRUE

# ------------------------------------------------------------
# 7. NORMALIZE INDICATORS TO 0–100
# ------------------------------------------------------------

# Min-max normalization among the FIVE ranked cities.
#
# Lower is better for distances and housing ratios.
#
# Best observed value = 100
# Worst observed value = 0
#
# If all five values are identical, the indicator
# cannot discriminate among cities and is left NA.
#
# Amsterdam is displayed as an external benchmark,
# but does not influence score normalization.

normalize_indicator <- function(values, direction) {
  
  minimum <- min(values)
  maximum <- max(values)
  
  if (maximum == minimum) {
    return(rep(NA_real_, length(values)))
  }
  
  score <- 100 * (values - minimum) /
    (maximum - minimum)
  
  if (direction == "lower") {
    score <- 100 - score
  }
  
  score
}

master$score_0_100 <- NA_real_

selected_keys <- unique(
  master[
    master$selected,
    c("category", "indicator")
  ]
)

for (i in seq_len(nrow(selected_keys))) {
  
  category_i <- selected_keys$category[i]
  indicator_i <- selected_keys$indicator[i]
  
  idx <- which(
    master$category == category_i &
      master$indicator == indicator_i
  )
  
  ranked_idx <- idx[
    !master$benchmark[idx]
  ]
  
  if (length(ranked_idx) != 5) {
    stop(
      "Expected five ranked cities for: ",
      indicator_i
    )
  }
  
  direction_i <- unique(master$direction[idx])
  
  if (length(direction_i) != 1) {
    stop("Inconsistent indicator direction.")
  }
  
  master$score_0_100[ranked_idx] <-
    normalize_indicator(
      master$value[ranked_idx],
      direction_i
    )
}

# ------------------------------------------------------------
# 8. CALCULATE PRELIMINARY CATEGORY SCORES
# ------------------------------------------------------------

cat("\n=== PRELIMINARY CATEGORY SCORES ===\n")

categories <- c(
  "Walkability",
  "Affordability",
  "Public transportation",
  "Liveliness",
  "Sustainability"
)

scoreboard <- expand.grid(
  city = ranked_cities,
  category = categories,
  stringsAsFactors = FALSE
)

scoreboard$score <- NA_real_
scoreboard$status <- "Not scored"

for (i in seq_len(nrow(scoreboard))) {
  
  city_i <- scoreboard$city[i]
  category_i <- scoreboard$category[i]
  
  rows <- master[
    master$city == city_i &
      master$category == category_i &
      master$selected,
  ]
  
  if (nrow(rows) == 0) next
  
  if (anyNA(rows$score_0_100)) {
    scoreboard$status[i] <- "Insufficient variation"
    next
  }
  
  scoreboard$score[i] <- mean(
    rows$score_0_100
  )
  
  scoreboard$status[i] <- if (
    category_i == "Public transportation"
  ) {
    "Provisional: rail proximity only"
  } else {
    "Preliminary"
  }
}

# ------------------------------------------------------------
# 9. CONSTRUCT CITY SCOREBOARD
# ------------------------------------------------------------

wide <- data.frame(
  city = ranked_cities,
  stringsAsFactors = FALSE
)

for (category_i in categories) {
  
  subset_i <- scoreboard[
    scoreboard$category == category_i,
  ]
  
  wide[[category_i]] <- subset_i$score[
    match(wide$city, subset_i$city)
  ]
}

# An overall score is NOT calculated because
# sustainability and full transit coverage are pending.

wide$overall_score <- NA_real_
wide$overall_rank <- NA_integer_

cat("\n")
print(wide, row.names = FALSE)

# ------------------------------------------------------------
# 10. DESCRIPTIVE RANKINGS BY CATEGORY
# ------------------------------------------------------------

cat("\n=== PRELIMINARY CATEGORY RANKINGS ===\n")

for (category_i in categories) {
  
  subset_i <- scoreboard[
    scoreboard$category == category_i &
      !is.na(scoreboard$score),
  ]
  
  cat("\nCATEGORY:", category_i, "\n")
  
  if (nrow(subset_i) == 0) {
    cat("Not yet scored\n")
    next
  }
  
  subset_i <- subset_i[
    order(-subset_i$score),
  ]
  
  subset_i$rank <- rank(
    -subset_i$score,
    ties.method = "min"
  )
  
  print(
    subset_i[c("rank", "city", "score", "status")],
    row.names = FALSE
  )
}

# ------------------------------------------------------------
# 11. DATA QUALITY CHECKS
# ------------------------------------------------------------

cat("\n=== DATA QUALITY CHECKS ===\n")

for (name in names(access_tables)) {
  
  df <- access_tables[[name]]
  
  cat("\n", name, "\n", sep = "")
  
  cat(
    "Minimum coverage:",
    round(min(as.numeric(df$coverage_pct)), 3),
    "%\n"
  )
  
  cat(
    "Maximum official-estimate difference:",
    round(
      max(abs(
        as.numeric(df$estimated_km) -
          as.numeric(df$official_km)
      )),
      4
    ),
    "km\n"
  )
}

cat("\nCBS import:\n")
cat("Rows:", nrow(cbs), "\n")
cat("Columns:", ncol(cbs), "\n")

if (ncol(cbs) < 2) {
  cat("WARNING: CBS dataset still appears misparsed.\n")
}

# ------------------------------------------------------------
# 12. SEARCH CBS FIELD NAMES FOR ENVIRONMENTAL DATA
# ------------------------------------------------------------

cat("\n=== ENVIRONMENTAL FIELD SEARCH ===\n")

keywords <- paste(
  c(
    "groen",
    "park",
    "lucht",
    "emissie",
    "energie",
    "duurzaam",
    "auto",
    "fiets",
    "natuur",
    "milieu",
    "afstand"
  ),
  collapse = "|"
)

environmental_fields <- names(cbs)[
  grepl(
    keywords,
    names(cbs),
    ignore.case = TRUE
  )
]

print(environmental_fields)

cat("\nNOTE: Field names are leads, not validated indicators.\n")

# ------------------------------------------------------------
# 13. EXPORT RESULTS
# ------------------------------------------------------------

cat("\n=== EXPORTING SCOREBOARD FILES ===\n")

write.csv(
  master,
  file.path(
    output_dir,
    "15_all_city_indicators.csv"
  ),
  row.names = FALSE,
  na = ""
)

write.csv(
  indicator_catalog,
  file.path(
    output_dir,
    "15_indicator_catalog.csv"
  ),
  row.names = FALSE
)

write.csv(
  scoreboard,
  file.path(
    output_dir,
    "15_category_scores_long.csv"
  ),
  row.names = FALSE,
  na = ""
)

write.csv(
  wide,
  file.path(
    output_dir,
    "15_preliminary_city_scoreboard.csv"
  ),
  row.names = FALSE,
  na = ""
)

# ------------------------------------------------------------
# 14. RECORD SCORING ASSUMPTIONS
# ------------------------------------------------------------

notes <- c(
  "RANDSTAD LIVING INDEX — SCRIPT 15",
  "",
  "STATUS: PRELIMINARY, NOT FINAL",
  "",
  "Ranked cities: Delft, Den Haag, Leiden, Rotterdam, Utrecht.",
  "Amsterdam: contextual benchmark only.",
  "",
  "NORMALIZATION:",
  "Each selected indicator is normalized from 0 to 100.",
  "Minimum and maximum are based on the five ranked cities.",
  "Lower values are preferred for distances and housing ratios.",
  "Constant indicators are not scored.",
  "",
  "CATEGORY AGGREGATION:",
  "Selected indicators are equally weighted within categories.",
  "The five final categories are intended to have equal weight.",
  "",
  "WALKABILITY:",
  "Uses existing everyday-access distance indicators.",
  "Family-service distances are supporting evidence.",
  "",
  "AFFORDABILITY:",
  "Uses the existing house-price-to-income ratio.",
  "This does not measure rental affordability.",
  "",
  "PUBLIC TRANSPORTATION:",
  "Currently uses train-station proximity only.",
  "GTFS service frequency and local transit coverage pending.",
  "Current category score is provisional.",
  "",
  "LIVELINESS:",
  "Uses existing social and cultural accessibility indicators.",
  "Venue opening hours and quality are not measured.",
  "",
  "SUSTAINABILITY:",
  "Not scored.",
  "Independent environmental data still required.",
  "",
  "OVERALL:",
  "No overall score or ranking calculated.",
  "",
  "CAUTION:",
  "Scores are relative to this small set of five cities.",
  "Min-max normalization can exaggerate small differences.",
  "Indicator definitions and weighting require review.",
  "Results must not be presented as a completed index."
)

writeLines(
  notes,
  file.path(
    output_dir,
    "15_scoring_assumptions.txt"
  )
)

# ------------------------------------------------------------
# 15. FINAL REPORT
# ------------------------------------------------------------

cat("\n====================================================\n")
cat("SCRIPT 15 COMPLETE\n")
cat("====================================================\n")

cat("\nOUTPUT DIRECTORY:\n")
cat(normalizePath(output_dir), "\n")

cat("\nFILES CREATED:\n")
print(list.files(output_dir, pattern = "^15_"))

cat("\nSCORING SUMMARY:\n")
cat("Walkability: preliminary\n")
cat("Affordability: preliminary\n")
cat("Public transit: rail-only provisional\n")
cat("Liveliness: preliminary\n")
cat("Sustainability: pending\n")
cat("Overall city ranking: NOT calculated\n")

cat("\nNEXT STEP:\n")
cat("Review indicator values and provisional scores.\n")
cat("Validate transit and environmental data.\n")
cat("Then construct the final index and visualization.\n")

cat("\nNo original datasets or maps were modified.\n")
