
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 16 — VALIDATION + RANK-BASED SCOREBOARD
#
# Primary scoring:
#   1 = best, 5 = worst
#   Lower average rank = better
#
# No arbitrary 0–100 normalization.
# No artificial scores out of 10.
#
# Amsterdam is an unranked benchmark.
# Transit is PROVISIONAL (rail proximity only).
# Sustainability is PENDING.
#
# Does not modify existing input files or Script 15.
# ============================================================

options(scipen = 999, width = 180)

cat("\n")
cat("====================================================\n")
cat("RANDSTAD LIVING INDEX — SCRIPT 16\n")
cat("VALIDATION AND RANK-BASED SCOREBOARD\n")
cat("====================================================\n")

# ------------------------------------------------------------
# 1. PROJECT SETUP
# ------------------------------------------------------------

input_dir <- "outputs/final datasets"
output_dir <- "outputs/scoreboard"

if (!dir.exists(input_dir)) {
  stop("Input folder not found. Open the R project first.")
}

dir.create(
  output_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

ranked_cities <- c(
  "Delft",
  "Den Haag",
  "Leiden",
  "Rotterdam",
  "Utrecht"
)

all_cities <- c(ranked_cities, "Amsterdam")

categories <- c(
  "Walkability",
  "Affordability",
  "Public transportation",
  "Liveliness",
  "Sustainability"
)

# ------------------------------------------------------------
# 2. READ CSV FILES
# ------------------------------------------------------------

read_data <- function(filename) {
  
  path <- file.path(input_dir, filename)
  
  if (!file.exists(path)) {
    stop("Missing required file: ", path)
  }
  
  df <- read.csv(
    path,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    fileEncoding = "UTF-8-BOM"
  )
  
  cat(
    "Loaded:", filename,
    "| Rows:", nrow(df),
    "| Columns:", ncol(df), "\n"
  )
  
  df
}

cat("\n=== LOADING EXISTING DATA ===\n")

walk <- read_data("walkable_access_2024.csv")
family <- read_data("family_services_2024.csv")
rail <- read_data("rail_access_2024.csv")
social <- read_data("social_cultural_access_2024.csv")
housing <- read_data("housing_affordability_2024.csv")

# ------------------------------------------------------------
# 3. VALIDATE INPUT STRUCTURE
# ------------------------------------------------------------

cat("\n=== INPUT VALIDATION ===\n")

validation <- data.frame(
  dataset = character(),
  check = character(),
  result = character(),
  detail = character(),
  stringsAsFactors = FALSE
)

add_check <- function(dataset, check, result, detail) {
  
  validation[nrow(validation) + 1, ] <<- list(
    dataset,
    check,
    result,
    as.character(detail)
  )
}

access_tables <- list(
  Walkability = walk,
  Family_services = family,
  Rail = rail,
  Liveliness = social
)

required_access <- c(
  "city",
  "indicator",
  "official_km",
  "estimated_km",
  "coverage_pct"
)

for (name in names(access_tables)) {
  
  df <- access_tables[[name]]
  
  missing_cols <- setdiff(required_access, names(df))
  
  if (length(missing_cols) > 0) {
    stop(
      name, " missing columns: ",
      paste(missing_cols, collapse = ", ")
    )
  }
  
  city_ok <- setequal(unique(df$city), all_cities)
  
  add_check(
    name,
    "Six expected municipalities",
    if (city_ok) "PASS" else "FAIL",
    paste(unique(df$city), collapse = ", ")
  )
  
  if (!city_ok) {
    stop("Unexpected municipality coverage: ", name)
  }
  
  duplicate_count <- sum(
    duplicated(df[c("city", "indicator")])
  )
  
  add_check(
    name,
    "Unique city-indicator combinations",
    if (duplicate_count == 0) "PASS" else "FAIL",
    paste("Duplicates:", duplicate_count)
  )
  
  if (duplicate_count > 0) {
    stop("Duplicate city-indicator rows in ", name)
  }
  
  numeric_fields <- c(
    "official_km",
    "estimated_km",
    "coverage_pct"
  )
  
  for (field in numeric_fields) {
    if (!is.numeric(df[[field]])) {
      stop(name, ": ", field, " is not numeric.")
    }
  }
  
  missing_count <- sum(
    !is.finite(as.matrix(df[numeric_fields]))
  )
  
  add_check(
    name,
    "Finite numeric values",
    if (missing_count == 0) "PASS" else "FAIL",
    paste("Invalid entries:", missing_count)
  )
  
  if (missing_count > 0) {
    stop("Missing/non-finite values in ", name)
  }
  
  invalid_distances <- sum(
    df$official_km < 0 |
      df$estimated_km < 0
  )
  
  invalid_coverage <- sum(
    df$coverage_pct < 0 |
      df$coverage_pct > 100
  )
  
  if (invalid_distances > 0 || invalid_coverage > 0) {
    stop("Invalid distance or coverage values in ", name)
  }
  
  differences <- abs(
    df$estimated_km - df$official_km
  )
  
  max_difference <- max(differences)
  mean_difference <- mean(differences)
  
  # A 0.05 km difference is a useful diagnostic
  # because published CBS distances are rounded.
  # It is NOT a complete source-data validation.
  
  add_check(
    name,
    "Maximum official-estimate discrepancy",
    if (max_difference <= 0.05) "PASS" else "REVIEW",
    paste(
      round(max_difference, 4), "km;",
      "mean =", round(mean_difference, 4), "km"
    )
  )
  
  add_check(
    name,
    "Minimum reported population coverage",
    "INFO",
    paste(round(min(df$coverage_pct), 3), "%")
  )
}

# ------------------------------------------------------------
# 4. VALIDATE HOUSING CALCULATIONS
# ------------------------------------------------------------

required_housing <- c(
  "city",
  "sale_price_eur",
  "median_disposable_income_eur",
  "price_to_income"
)

if (!all(required_housing %in% names(housing))) {
  stop("Housing dataset missing required columns.")
}

if (!setequal(housing$city, all_cities) ||
    anyDuplicated(housing$city)) {
  stop("Housing city coverage or uniqueness failed.")
}

housing_numeric <- required_housing[-1]

if (!all(vapply(
  housing[housing_numeric],
  is.numeric,
  logical(1)
))) {
  stop("Housing values are not numeric.")
}

if (any(!is.finite(as.matrix(
  housing[housing_numeric]
)))) {
  stop("Missing/non-finite housing values.")
}

if (any(
  housing$sale_price_eur <= 0 |
  housing$median_disposable_income_eur <= 0
)) {
  stop("Housing prices/incomes must be positive.")
}

recalculated_ratio <- (
  housing$sale_price_eur /
    housing$median_disposable_income_eur
)

ratio_difference <- abs(
  recalculated_ratio - housing$price_to_income
)

max_ratio_difference <- max(ratio_difference)

add_check(
  "Housing",
  "Price-to-income arithmetic",
  if (max_ratio_difference < 0.0001) "PASS" else "FAIL",
  paste(
    "Maximum difference:",
    signif(max_ratio_difference, 6)
  )
)

if (max_ratio_difference >= 0.0001) {
  stop("Housing ratio calculation discrepancy.")
}

# ------------------------------------------------------------
# 5. BUILD COMPLETE INDICATOR TABLE
# ------------------------------------------------------------

cat("\n=== BUILDING MASTER INDICATOR TABLE ===\n")

make_access <- function(df, category, filename) {
  
  data.frame(
    city = df$city,
    category = category,
    indicator = df$indicator,
    raw_value = df$estimated_km,
    official_value = df$official_km,
    unit = "km",
    better = "lower",
    coverage_pct = df$coverage_pct,
    source = filename,
    stringsAsFactors = FALSE
  )
}

master <- rbind(
  make_access(
    walk, "Walkability",
    "walkable_access_2024.csv"
  ),
  make_access(
    family, "Supporting family services",
    "family_services_2024.csv"
  ),
  make_access(
    rail, "Public transportation",
    "rail_access_2024.csv"
  ),
  make_access(
    social, "Liveliness",
    "social_cultural_access_2024.csv"
  ),
  data.frame(
    city = housing$city,
    category = "Affordability",
    indicator = "House price / disposable income",
    raw_value = housing$price_to_income,
    official_value = NA_real_,
    unit = "ratio",
    better = "lower",
    coverage_pct = NA_real_,
    source = "housing_affordability_2024.csv",
    stringsAsFactors = FALSE
  )
)

master$benchmark <- master$city == "Amsterdam"
master$selected <- FALSE

# ------------------------------------------------------------
# 6. SELECT INDICATORS
# ------------------------------------------------------------

# All existing everyday-access measures are included.
# All six existing social/cultural measures are included.
#
# These are preliminary selections, not a claim that
# every measure is independent or equally important.
#
# Family services remain supporting indicators.
#
# Rail proximity is provisional until GTFS and
# local public transport coverage are incorporated.

master$selected[
  master$category %in% c(
    "Walkability",
    "Affordability",
    "Liveliness"
  )
] <- TRUE

master$selected[
  master$category == "Public transportation" &
    master$indicator == "Train stations"
] <- TRUE

if (!any(
  master$category == "Public transportation" &
  master$indicator == "Train stations"
)) {
  stop("Train stations indicator was not found.")
}

# ------------------------------------------------------------
# 7. RANK RAW INDICATOR VALUES
# ------------------------------------------------------------

cat("\n=== RANKING INDICATORS ===\n")

master$indicator_rank <- NA_real_

keys <- unique(
  master[
    master$selected,
    c("category", "indicator")
  ]
)

for (i in seq_len(nrow(keys))) {
  
  category_i <- keys$category[i]
  indicator_i <- keys$indicator[i]
  
  idx <- which(
    master$category == category_i &
      master$indicator == indicator_i &
      !master$benchmark
  )
  
  if (length(idx) != 5) {
    stop(
      "Expected five ranked cities for ",
      category_i, ": ", indicator_i
    )
  }
  
  values <- master$raw_value[idx]
  direction <- unique(master$better[idx])
  
  if (length(direction) != 1) {
    stop("Inconsistent indicator direction.")
  }
  
  # Average ranks for ties:
  # e.g. tied second/third = 2.5 each.
  #
  # Values are NOT rounded before ranking.
  
  master$indicator_rank[idx] <- if (
    direction == "lower"
  ) {
    rank(values, ties.method = "average")
  } else {
    rank(-values, ties.method = "average")
  }
}

# ------------------------------------------------------------
# 8. CATEGORY AVERAGE RANKS
# ------------------------------------------------------------

cat("\n=== CALCULATING CATEGORY RANKS ===\n")

category_results <- expand.grid(
  city = ranked_cities,
  category = categories,
  stringsAsFactors = FALSE
)

category_results$average_indicator_rank <- NA_real_
category_results$category_position <- NA_real_
category_results$indicators_used <- 0L
category_results$status <- "Pending"

for (category_i in categories) {
  
  if (category_i == "Sustainability") next
  
  for (city_i in ranked_cities) {
    
    idx <- which(
      master$city == city_i &
        master$category == category_i &
        master$selected
    )
    
    result_idx <- which(
      category_results$city == city_i &
        category_results$category == category_i
    )
    
    if (length(idx) == 0) next
    
    values <- master$indicator_rank[idx]
    
    if (anyNA(values)) {
      stop(
        "Missing indicator ranks: ",
        city_i, " / ", category_i
      )
    }
    
    category_results$average_indicator_rank[
      result_idx
    ] <- mean(values)
    
    category_results$indicators_used[
      result_idx
    ] <- length(values)
    
    category_results$status[result_idx] <- if (
      category_i == "Public transportation"
    ) {
      "PROVISIONAL: rail proximity only"
    } else {
      "PRELIMINARY"
    }
  }
  
  # Category position is the rank of each city's
  # average indicator rank.
  #
  # Category positions are used for equal-category
  # weighting in the provisional overall comparison.
  
  idx_cat <- which(
    category_results$category == category_i
  )
  
  values <- category_results$average_indicator_rank[
    idx_cat
  ]
  
  if (all(is.finite(values))) {
    category_results$category_position[idx_cat] <-
      rank(values, ties.method = "average")
  }
}

# ------------------------------------------------------------
# 9. CREATE PROVISIONAL CITY SCOREBOARD
# ------------------------------------------------------------

cat("\n=== BUILDING CITY SCOREBOARD ===\n")

scoreboard <- data.frame(
  city = ranked_cities,
  stringsAsFactors = FALSE
)

for (category_i in categories) {
  
  subset_i <- category_results[
    category_results$category == category_i,
  ]
  
  column_name <- gsub(
    " ", "_", tolower(category_i)
  )
  
  scoreboard[[paste0(
    column_name, "_avg_indicator_rank"
  )]] <- subset_i$average_indicator_rank[
    match(scoreboard$city, subset_i$city)
  ]
  
  scoreboard[[paste0(
    column_name, "_position"
  )]] <- subset_i$category_position[
    match(scoreboard$city, subset_i$city)
  ]
}

# Four-category exploratory comparison.
#
# Every available category has equal weight.
# Sustainability is NOT included.
#
# Transit remains provisional.
#
# Therefore this is NOT the final index.

provisional_categories <- c(
  "walkability_position",
  "affordability_position",
  "public_transportation_position",
  "liveliness_position"
)

if (anyNA(scoreboard[provisional_categories])) {
  stop("Incomplete provisional category positions.")
}

scoreboard$provisional_mean_rank <- rowMeans(
  scoreboard[provisional_categories]
)

scoreboard$provisional_position <- rank(
  scoreboard$provisional_mean_rank,
  ties.method = "average"
)

scoreboard <- scoreboard[
  order(
    scoreboard$provisional_mean_rank,
    scoreboard$city
  ),
]

rownames(scoreboard) <- NULL

# ------------------------------------------------------------
# 10. DISPLAY RESULTS
# ------------------------------------------------------------

cat("\n")
cat("====================================================\n")
cat("PRELIMINARY CATEGORY POSITIONS\n")
cat("====================================================\n")

display <- data.frame(
  City = scoreboard$city,
  Walkability = scoreboard$walkability_position,
  Affordability = scoreboard$affordability_position,
  Transit_rail_only =
    scoreboard$public_transportation_position,
  Liveliness = scoreboard$liveliness_position,
  Mean_rank = round(
    scoreboard$provisional_mean_rank, 3
  ),
  Provisional_position =
    scoreboard$provisional_position
)

print(display, row.names = FALSE)

cat("\n")
cat("WARNING: This is NOT a final livability ranking.\n")
cat("Sustainability is missing.\n")
cat("Transit only measures train-station proximity.\n")
cat("No absolute quality scores are claimed.\n")

# ------------------------------------------------------------
# 11. RAW MEASUREMENT SUMMARY
# ------------------------------------------------------------

cat("\n=== RAW MEASUREMENTS AND RANKS ===\n")

selected_data <- master[
  master$selected,
  c(
    "city",
    "category",
    "indicator",
    "raw_value",
    "unit",
    "indicator_rank",
    "benchmark"
  )
]

selected_data <- selected_data[
  order(
    selected_data$category,
    selected_data$indicator,
    selected_data$indicator_rank,
    na.last = TRUE
  ),
]

print(selected_data, row.names = FALSE)

# ------------------------------------------------------------
# 12. CHECK CBS FILE FORMAT
# ------------------------------------------------------------

cat("\n=== CBS FILE FORMAT DIAGNOSTIC ===\n")

cbs_path <- file.path(
  input_dir,
  "cbs_2024_all_fields.csv"
)

if (file.exists(cbs_path)) {
  
  header <- readLines(
    cbs_path,
    n = 1,
    warn = FALSE
  )
  
  count_separator <- function(x, separator) {
    matches <- gregexpr(
      separator,
      x,
      fixed = TRUE
    )[[1]]
    
    if (length(matches) == 1 &&
        matches[1] == -1) {
      return(0L)
    }
    
    length(matches)
  }
  
  separator_counts <- c(
    commas = count_separator(header, ","),
    semicolons = count_separator(header, ";"),
    tabs = count_separator(header, "\t")
  )
  
  print(separator_counts)
  
  cat(
    "Likely delimiter:",
    names(which.max(separator_counts)),
    "\n"
  )
  
  # This is a diagnostic only.
  # Do not assume the file is correctly parsed
  # solely from the header separator count.
  
} else {
  cat("CBS file not found.\n")
}

# ------------------------------------------------------------
# 13. EXPORT ALL RESULTS
# ------------------------------------------------------------

cat("\n=== EXPORTING FILES ===\n")

write.csv(
  master,
  file.path(
    output_dir,
    "16_all_indicators_and_ranks.csv"
  ),
  row.names = FALSE,
  na = ""
)

write.csv(
  category_results,
  file.path(
    output_dir,
    "16_category_rank_details.csv"
  ),
  row.names = FALSE,
  na = ""
)

write.csv(
  scoreboard,
  file.path(
    output_dir,
    "16_provisional_rank_scoreboard.csv"
  ),
  row.names = FALSE,
  na = ""
)

write.csv(
  validation,
  file.path(
    output_dir,
    "16_data_validation.csv"
  ),
  row.names = FALSE
)

write.csv(
  display,
  file.path(
    output_dir,
    "16_readable_scoreboard.csv"
  ),
  row.names = FALSE
)

# ------------------------------------------------------------
# 14. METHODOLOGY NOTES
# ------------------------------------------------------------

notes <- c(
  "RANDSTAD LIVING INDEX — SCRIPT 16",
  "",
  "STATUS: EXPLORATORY / PRELIMINARY",
  "",
  "RANKING METHOD",
  "1 = best among five ranked cities.",
  "5 = worst among five ranked cities.",
  "Ties receive average ranks.",
  "Amsterdam is excluded from rankings.",
  "",
  "INDICATOR LEVEL",
  "Rank raw numerical measurements.",
  "No min-max normalization.",
  "Do not round before ranking.",
  "",
  "CATEGORY LEVEL",
  "Average selected indicator ranks.",
  "Then rank category averages to obtain",
  "category positions.",
  "",
  "PROVISIONAL OVERALL COMPARISON",
  "Average four available category positions.",
  "Lowest mean rank wins.",
  "Equal weight per available category.",
  "",
  "IMPORTANT LIMITATIONS",
  "Sustainability is missing.",
  "Transit uses train-station proximity only.",
  "This is not a final five-category ranking.",
  "",
  "WALKABILITY",
  "Existing proximity measures are used.",
  "Walking network quality is not measured.",
  "A rank of 5 does not mean poor walkability.",
  "",
  "AFFORDABILITY",
  "Based on house-price-to-income ratio.",
  "Rental affordability is not represented.",
  "",
  "VALIDATION",
  "Checks are internal consistency checks.",
  "They do not independently verify CBS sources.",
  "Published CBS distances may be rounded.",
  "",
  "NO ABSOLUTE SCORES",
  "No city is assigned a score out of 10.",
  "Absolute quality benchmarks require",
  "independent methodological justification.",
  "",
  "NEXT STEPS",
  "Audit indicator definitions.",
  "Integrate municipal GTFS transit measures.",
  "Obtain independent environmental indicators.",
  "Recalculate final five-category rankings.",
  "Perform indicator and weight sensitivity tests."
)

writeLines(
  notes,
  file.path(
    output_dir,
    "16_rank_methodology.txt"
  )
)

# ------------------------------------------------------------
# 15. FINAL VALIDATION SUMMARY
# ------------------------------------------------------------

cat("\n=== VALIDATION SUMMARY ===\n")

print(validation, row.names = FALSE)

cat("\n")
cat("====================================================\n")
cat("SCRIPT 16 COMPLETE\n")
cat("====================================================\n")

cat("\nSaved to:\n")
cat(normalizePath(output_dir), "\n")

cat("\nCreated files:\n")
print(
  list.files(
    output_dir,
    pattern = "^16_"
  )
)

cat("\nNEXT:\n")
cat("Review raw values and preliminary rankings.\n")
cat("Complete transit and sustainability.\n")
cat("Then publish the final five-category index.\n")

cat("\nExisting input files were not modified.\n")
