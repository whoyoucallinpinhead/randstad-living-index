
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 21 — FINAL FIVE-CATEGORY INDEX
# December 2026
#
# Five categories, equally weighted:
#   Walkable Access
#   Housing Affordability
#   Public Transportation
#   Social & Cultural Access
#   Family Services
#
# Five ranked cities. Amsterdam is unscored.
#
# This script:
#   - Validates existing datasets
#   - Calculates category rankings
#   - Calculates overall rankings and tiebreakers
#   - Audits category tiebreakers
#   - Performs weight sensitivity analysis
#   - Exports five analytical CSV tables
#   - Creates ONE consolidated six-column scoreboard
#   - Exports the scoreboard as PNG and PDF
#   - Writes the methodology snapshot
#   - Removes obsolete separate overall-ranking graphics
#
# The sixth column displays final overall position
# and mean category rank.
#
# Green = strongest rank; peach = weakest rank.
# ============================================================

library(ggplot2)

options(scipen = 999, width = 160)

# ------------------------------------------------------------
# 1. PROJECT SETTINGS
# ------------------------------------------------------------

cities <- c(
  "Delft",
  "Den Haag",
  "Leiden",
  "Rotterdam",
  "Utrecht"
)

all_cities <- c(cities, "Amsterdam")

categories <- c(
  "Walkable Access",
  "Housing Affordability",
  "Public Transportation",
  "Social & Cultural Access",
  "Family Services"
)

input_dir <- "outputs/final datasets"
transit_dir <- "outputs/transit_final"
out_dir <- "outputs/final_scoreboard"

dir.create(
  out_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

cat("\n========================================\n")
cat("RANDSTAD LIVING INDEX — FINAL ANALYSIS\n")
cat("========================================\n")

# ------------------------------------------------------------
# 2. INPUT HELPERS
# ------------------------------------------------------------

read_input <- function(path) {
  
  if (!file.exists(path)) {
    stop("Required input not found: ", path)
  }
  
  x <- read.csv(
    path,
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
  
  cat("Loaded:", path, "|", nrow(x), "rows\n")
  
  x
}

validate_cities <- function(x, expected, name) {
  
  if (!"city" %in% names(x)) {
    stop(name, ": missing city column.")
  }
  
  if (
    nrow(x) != length(expected) ||
    anyDuplicated(x$city) ||
    !setequal(x$city, expected)
  ) {
    stop(name, ": incorrect municipality coverage.")
  }
}

validate_access <- function(x, expected, name) {
  
  needed <- c(
    "city",
    "indicator",
    "official_km",
    "estimated_km",
    "coverage_pct"
  )
  
  if (!all(needed %in% names(x))) {
    stop(
      name, ": missing columns: ",
      paste(setdiff(needed, names(x)), collapse = ", ")
    )
  }
  
  if (!setequal(unique(x$city), all_cities)) {
    stop(name, ": incorrect city set.")
  }
  
  if (!setequal(unique(x$indicator), expected)) {
    stop(name, ": unexpected indicator names.")
  }
  
  if (nrow(x) != 6 * length(expected)) {
    stop(name, ": unexpected number of records.")
  }
  
  if (anyDuplicated(x[c("city", "indicator")])) {
    stop(name, ": duplicated city-indicator records.")
  }
  
  for (indicator in expected) {
    
    y <- x[x$indicator == indicator, ]
    
    if (
      !setequal(y$city, all_cities) ||
      nrow(y) != 6
    ) {
      stop(name, ": incomplete ", indicator)
    }
  }
  
  numeric_fields <- c(
    "official_km",
    "estimated_km",
    "coverage_pct"
  )
  
  if (!all(vapply(
    x[numeric_fields],
    is.numeric,
    logical(1)
  ))) {
    stop(name, ": numeric columns parsed incorrectly.")
  }
  
  if (any(!is.finite(as.matrix(
    x[numeric_fields]
  )))) {
    stop(name, ": invalid or missing numerical values.")
  }
  
  if (
    any(x$estimated_km < 0) ||
    any(x$official_km < 0) ||
    any(x$coverage_pct < 0) ||
    any(x$coverage_pct > 100)
  ) {
    stop(name, ": values outside valid ranges.")
  }
  
  if (any(
    x$coverage_pct[x$city != "Amsterdam"] < 90
  )) {
    stop(name, ": insufficient population coverage.")
  }
  
  difference <- abs(
    x$estimated_km - x$official_km
  )
  
  cat(
    name,
    "— largest official/estimated difference:",
    round(max(difference), 4),
    "km\n"
  )
  
  if (max(difference) > 0.051) {
    stop(
      name,
      ": discrepancy exceeds rounding tolerance."
    )
  }
  
  invisible(TRUE)
}

# ------------------------------------------------------------
# 3. LOAD AND VALIDATE DATA
# ------------------------------------------------------------

walk <- read_input(
  file.path(input_dir, "walkable_access_2024.csv")
)

housing <- read_input(
  file.path(input_dir, "housing_affordability_2024.csv")
)

social <- read_input(
  file.path(input_dir, "social_cultural_access_2024.csv")
)

family <- read_input(
  file.path(input_dir, "family_services_2024.csv")
)

transit <- read_input(
  file.path(transit_dir, "19_final_transit_ranking.csv")
)

walk_indicators <- c(
  "Large supermarkets",
  "Other daily-goods shops",
  "GP practices",
  "Pharmacies"
)

social_indicators <- c(
  "Cafes",
  "Restaurants",
  "Libraries",
  "Museums",
  "Cinemas",
  "Performing arts"
)

family_indicators <- c(
  "Childcare",
  "Primary schools",
  "Secondary schools"
)

validate_access(
  walk,
  walk_indicators,
  "Walkable Access"
)

validate_access(
  social,
  social_indicators,
  "Social & Cultural Access"
)

validate_access(
  family,
  family_indicators,
  "Family Services"
)

# ------------------------------------------------------------
# 4. RANK ACCESS INDICATORS
# ------------------------------------------------------------

rank_access_category <- function(
    x,
    category_name,
    wanted,
    source_file
) {
  
  details <- list()
  
  for (indicator_name in wanted) {
    
    z <- x[
      x$indicator == indicator_name &
        x$city %in% cities,
    ]
    
    z <- z[match(cities, z$city), ]
    
    if (nrow(z) != 5 || anyNA(z$city)) {
      stop("Indicator incomplete: ", indicator_name)
    }
    
    details[[indicator_name]] <- data.frame(
      city = z$city,
      category = category_name,
      indicator = indicator_name,
      raw_value = z$estimated_km,
      unit = "km",
      indicator_rank = rank(
        z$estimated_km,
        ties.method = "average"
      ),
      coverage_pct = z$coverage_pct,
      source_file = source_file,
      stringsAsFactors = FALSE
    )
  }
  
  detail <- do.call(rbind, details)
  rownames(detail) <- NULL
  
  summary <- data.frame(
    city = cities,
    category = category_name,
    average_indicator_rank = NA_real_,
    secondary_mean_distance_km = NA_real_,
    category_rank = NA_integer_,
    indicators_used = length(wanted),
    method = "Mean indicator rank; raw distance tiebreak",
    stringsAsFactors = FALSE
  )
  
  for (i in seq_along(cities)) {
    
    y <- detail[detail$city == cities[i], ]
    
    summary$average_indicator_rank[i] <-
      mean(y$indicator_rank)
    
    summary$secondary_mean_distance_km[i] <-
      mean(y$raw_value)
  }
  
  ordered <- order(
    summary$average_indicator_rank,
    summary$secondary_mean_distance_km,
    summary$city
  )
  
  summary$category_rank[ordered] <- 1:5
  
  if (!identical(
    sort(summary$category_rank),
    1:5
  )) {
    stop("Category ranking failed: ", category_name)
  }
  
  list(
    detail = detail,
    summary = summary
  )
}

walk_result <- rank_access_category(
  walk,
  "Walkable Access",
  walk_indicators,
  "walkable_access_2024.csv"
)

social_result <- rank_access_category(
  social,
  "Social & Cultural Access",
  social_indicators,
  "social_cultural_access_2024.csv"
)

family_result <- rank_access_category(
  family,
  "Family Services",
  family_indicators,
  "family_services_2024.csv"
)

# ------------------------------------------------------------
# 5. HOUSING AFFORDABILITY
# ------------------------------------------------------------

needed_housing <- c(
  "city",
  "sale_price_eur",
  "median_disposable_income_eur",
  "price_to_income"
)

if (!all(needed_housing %in% names(housing))) {
  stop("Housing CSV missing required fields.")
}

validate_cities(
  housing,
  all_cities,
  "Housing affordability"
)

housing_fields <- needed_housing[-1]

if (!all(vapply(
  housing[housing_fields],
  is.numeric,
  logical(1)
))) {
  stop("Housing values are not numeric.")
}

if (
  any(!is.finite(as.matrix(housing[housing_fields]))) ||
  any(housing$sale_price_eur <= 0) ||
  any(housing$median_disposable_income_eur <= 0)
) {
  stop("Invalid housing price or income.")
}

calculated_ratio <- (
  housing$sale_price_eur /
    housing$median_disposable_income_eur
)

if (
  max(abs(
    calculated_ratio - housing$price_to_income
  )) > 0.0001
) {
  stop("Housing price/income ratio mismatch.")
}

h <- housing[match(cities, housing$city), ]

housing_order <- order(
  h$price_to_income,
  h$city
)

housing_rank <- integer(5)
housing_rank[housing_order] <- 1:5

housing_summary <- data.frame(
  city = h$city,
  category = "Housing Affordability",
  average_indicator_rank = as.numeric(housing_rank),
  secondary_mean_distance_km = NA_real_,
  category_rank = housing_rank,
  indicators_used = 1L,
  method = "Lower price-to-income ratio wins",
  stringsAsFactors = FALSE
)

housing_detail <- data.frame(
  city = h$city,
  category = "Housing Affordability",
  indicator = "Home sale price / household income",
  raw_value = h$price_to_income,
  unit = "ratio",
  indicator_rank = as.numeric(housing_rank),
  coverage_pct = NA_real_,
  source_file = "housing_affordability_2024.csv",
  stringsAsFactors = FALSE
)

# ------------------------------------------------------------
# 6. PUBLIC TRANSPORTATION
# ------------------------------------------------------------

transit_needed <- c(
  "city",
  "transit_rank",
  "accessibility",
  "service_intensity",
  "offpeak_availability",
  "access_rank",
  "service_rank",
  "offpeak_rank",
  "weighted_rank"
)

if (!all(transit_needed %in% names(transit))) {
  stop("Script 19 transit results incomplete.")
}

validate_cities(
  transit,
  cities,
  "Public transportation"
)

if (!identical(
  sort(as.integer(transit$transit_rank)),
  1:5
)) {
  stop("Transit ranks must be 1,2,3,4,5.")
}

transit_numeric <- setdiff(transit_needed, "city")

if (!all(vapply(
  transit[transit_numeric],
  is.numeric,
  logical(1)
))) {
  stop("Transit data contain nonnumeric values.")
}

if (any(!is.finite(as.matrix(
  transit[transit_numeric]
)))) {
  stop("Transit data contain invalid numeric values.")
}

t <- transit[match(cities, transit$city), ]

transit_summary <- data.frame(
  city = t$city,
  category = "Public Transportation",
  average_indicator_rank = t$weighted_rank,
  secondary_mean_distance_km = NA_real_,
  category_rank = as.integer(t$transit_rank),
  indicators_used = 3L,
  method = "Script 19 weighted transit ranking",
  stringsAsFactors = FALSE
)

transit_detail <- rbind(
  data.frame(
    city = t$city,
    category = "Public Transportation",
    indicator = "Frequent-stop coverage",
    raw_value = t$accessibility,
    unit = "percent",
    indicator_rank = t$access_rank,
    coverage_pct = NA_real_,
    source_file = "19_final_transit_ranking.csv"
  ),
  data.frame(
    city = t$city,
    category = "Public Transportation",
    indicator = "Stop-level service per 1,000 residents",
    raw_value = t$service_intensity,
    unit = "departures/hour/1,000",
    indicator_rank = t$service_rank,
    coverage_pct = NA_real_,
    source_file = "19_final_transit_ranking.csv"
  ),
  data.frame(
    city = t$city,
    category = "Public Transportation",
    indicator = "Off-peak frequent-stop coverage",
    raw_value = t$offpeak_availability,
    unit = "percent",
    indicator_rank = t$offpeak_rank,
    coverage_pct = NA_real_,
    source_file = "19_final_transit_ranking.csv"
  )
)

# ------------------------------------------------------------
# 7. COMBINE FIVE CATEGORIES
# ------------------------------------------------------------

category_results <- rbind(
  walk_result$summary,
  housing_summary,
  transit_summary,
  social_result$summary,
  family_result$summary
)

indicator_results <- rbind(
  walk_result$detail,
  housing_detail,
  transit_detail,
  social_result$detail,
  family_result$detail
)

rownames(category_results) <- NULL
rownames(indicator_results) <- NULL

scores <- data.frame(
  city = cities,
  stringsAsFactors = FALSE
)

for (category_name in categories) {
  
  x <- category_results[
    category_results$category == category_name,
  ]
  
  if (
    !setequal(x$city, cities) ||
    nrow(x) != 5
  ) {
    stop("Incomplete category: ", category_name)
  }
  
  if (!identical(
    sort(as.integer(x$category_rank)),
    1:5
  )) {
    stop("Invalid category positions: ", category_name)
  }
  
  scores[[category_name]] <- as.integer(
    x$category_rank[
      match(scores$city, x$city)
    ]
  )
}

# Equal 20% category weights.

scores$mean_category_rank <- rowMeans(
  scores[categories]
)

scores$first_places <- rowSums(
  scores[categories] == 1
)

scores$second_places <- rowSums(
  scores[categories] == 2
)

scores$third_places <- rowSums(
  scores[categories] == 3
)

# Overall tiebreakers:
# 1. Lowest average category rank
# 2. Most first places
# 3. Most second places
# 4. Most third places
# 5. Alphabetical order

scores <- scores[
  order(
    scores$mean_category_rank,
    -scores$first_places,
    -scores$second_places,
    -scores$third_places,
    scores$city
  ),
]

scores$final_rank <- seq_len(nrow(scores))

scores <- scores[
  ,
  c(
    "final_rank",
    "city",
    categories,
    "mean_category_rank",
    "first_places",
    "second_places",
    "third_places"
  )
]

rownames(scores) <- NULL

# ------------------------------------------------------------
# 8. CATEGORY TIEBREAKER AUDIT
# ------------------------------------------------------------

tie_rows <- list()

for (category_name in c(
  "Walkable Access",
  "Social & Cultural Access",
  "Family Services"
)) {
  
  x <- category_results[
    category_results$category == category_name,
  ]
  
  for (i in 1:4) {
    for (j in (i + 1):5) {
      
      if (
        abs(
          x$average_indicator_rank[i] -
          x$average_indicator_rank[j]
        ) < 0.000000001
      ) {
        
        tie_rows[[length(tie_rows) + 1]] <-
          data.frame(
            category = category_name,
            city_a = x$city[i],
            city_b = x$city[j],
            tied_indicator_mean =
              x$average_indicator_rank[i],
            mean_distance_a_km =
              x$secondary_mean_distance_km[i],
            mean_distance_b_km =
              x$secondary_mean_distance_km[j],
            winning_city = if (
              x$category_rank[i] <
              x$category_rank[j]
            ) x$city[i] else x$city[j],
            stringsAsFactors = FALSE
          )
      }
    }
  }
}

if (length(tie_rows)) {
  
  tiebreak_audit <- do.call(
    rbind,
    tie_rows
  )
  
} else {
  
  tiebreak_audit <- data.frame(
    category = character(),
    city_a = character(),
    city_b = character(),
    tied_indicator_mean = numeric(),
    mean_distance_a_km = numeric(),
    mean_distance_b_km = numeric(),
    winning_city = character()
  )
}

# ------------------------------------------------------------
# 9. SENSITIVITY ANALYSIS
# ------------------------------------------------------------

weight_scenarios <- list(
  "Equal 20% weights" = rep(0.20, 5)
)

for (category_name in categories) {
  
  w <- rep(0.15, 5)
  w[match(category_name, categories)] <- 0.40
  
  weight_scenarios[[
    paste("Emphasize", category_name)
  ]] <- w
}

sensitivity_rows <- list()

for (scenario_name in names(weight_scenarios)) {
  
  weights <- weight_scenarios[[scenario_name]]
  
  weighted_mean <- as.numeric(
    as.matrix(scores[categories]) %*% weights
  )
  
  ordering <- order(
    weighted_mean,
    -scores$first_places,
    -scores$second_places,
    -scores$third_places,
    scores$city
  )
  
  scenario_position <- integer(5)
  scenario_position[ordering] <- 1:5
  
  sensitivity_rows[[
    length(sensitivity_rows) + 1
  ]] <- data.frame(
    scenario = scenario_name,
    city = scores$city,
    weighted_mean_rank = weighted_mean,
    overall_position = scenario_position,
    stringsAsFactors = FALSE
  )
}

sensitivity <- do.call(
  rbind,
  sensitivity_rows
)

range_by_city <- tapply(
  sensitivity$overall_position,
  sensitivity$city,
  function(v) {
    paste0(min(v), "-", max(v))
  }
)

scores$sensitivity_rank_range <- unname(
  range_by_city[scores$city]
)

# ------------------------------------------------------------
# 10. EXPORT DATA TABLES
# ------------------------------------------------------------

write.csv(
  scores,
  file.path(out_dir, "21_final_city_scoreboard.csv"),
  row.names = FALSE
)

write.csv(
  category_results,
  file.path(out_dir, "21_category_rank_details.csv"),
  row.names = FALSE
)

write.csv(
  indicator_results,
  file.path(out_dir, "21_indicator_rank_details.csv"),
  row.names = FALSE
)

write.csv(
  sensitivity,
  file.path(out_dir, "21_weight_sensitivity.csv"),
  row.names = FALSE
)

write.csv(
  tiebreak_audit,
  file.path(out_dir, "21_rank_tiebreakers.csv"),
  row.names = FALSE
)

# ------------------------------------------------------------
# 11. FINAL CONSOLIDATED SCOREBOARD
# ------------------------------------------------------------

# Six columns:
#   Five category positions
#   One overall final rank
#
# Overall final rank uses the same color scale
# as the five categories.
#
# The overall tile displays:
#   #1 (1.40)
#   #2 (2.60)
#   ...
#
# Final positions are calculated, never hardcoded.

plot_cities <- paste0(
  "#",
  scores$final_rank,
  "  ",
  scores$city
)

display_columns <- c(
  categories,
  "Overall Rank"
)

category_rows <- lapply(
  categories,
  function(cat_name) {
    
    data.frame(
      city_label = plot_cities,
      column = cat_name,
      tile_rank = scores[[cat_name]],
      tile_label = as.character(scores[[cat_name]]),
      stringsAsFactors = FALSE
    )
  }
)

overall_rows <- data.frame(
  city_label = plot_cities,
  column = "Overall Rank",
  tile_rank = scores$final_rank,
  tile_label = sprintf(
    "#%d (%.2f)",
    scores$final_rank,
    scores$mean_category_rank
  ),
  stringsAsFactors = FALSE
)

long <- do.call(
  rbind,
  c(category_rows, list(overall_rows))
)

long$city_label <- factor(
  long$city_label,
  levels = rev(plot_cities)
)

long$column <- factor(
  long$column,
  levels = display_columns
)

column_labels <- c(
  "Walkable\nAccess",
  "Housing\nAffordability",
  "Public\nTransportation",
  "Social & Cultural\nAccess",
  "Family\nServices",
  "Overall Rank\n(mean category rank)"
)

names(column_labels) <- display_columns

# Exact five-color palette.
# Green for rank 1, peach for rank 5.
# Intermediate ranks are progressively warmer.

rank_colors <- c(
  "1" = "#BFE4D4",
  "2" = "#CFE0D2",
  "3" = "#DDD9CE",
  "4" = "#E8D1C7",
  "5" = "#F2C7BF"
)

long$rank_color <- factor(
  long$tile_rank,
  levels = 1:5
)

p1 <- ggplot(
  long,
  aes(
    x = column,
    y = city_label,
    fill = rank_color
  )
) +
  
  geom_tile(
    width = 0.94,
    height = 0.88,
    color = "white",
    linewidth = 2
  ) +
  
  geom_text(
    aes(label = tile_label),
    size = 6.3,
    fontface = "bold",
    color = "#24323B"
  ) +
  
  scale_fill_manual(
    values = rank_colors,
    drop = FALSE
  ) +
  
  scale_x_discrete(
    position = "top",
    labels = column_labels,
    expand = expansion(add = 0.52)
  ) +
  
  scale_y_discrete(
    expand = expansion(add = 0.45)
  ) +
  
  labs(
    title = "Overall Randstad Living Index",
    
    subtitle = paste(
      "Final five-category comparison |",
      "1 (green) = strongest,",
      "5 (peach) = weakest |",
      "20% per category"
    ),
    
    x = NULL,
    y = NULL,
    
    caption = paste0(
      "Five municipalities are ranked;",
      "Amsterdam is an unscored benchmark.\n",
      "Category ranks compare the selected group only;",
      " they are not absolute quality scores.\n",
      "Overall position is based on the mean of five",
      " equally weighted category ranks (lower is better).\n",
      "Utrecht and Leiden both average 4.00;",
      " Utrecht wins the tie on second-place finishes",
      " (1 versus 0)."
    )
  ) +
  
  theme_minimal(base_size = 12) +
  
  theme(
    plot.title = element_text(
      face = "bold",
      size = 22,
      color = "#24323B"
    ),
    
    plot.subtitle = element_text(
      size = 11,
      color = "grey40",
      margin = margin(b = 5)
    ),
    
    axis.text.x.top = element_text(
      face = "bold",
      size = 10.5,
      color = "#34434D",
      lineheight = 1.15,
      margin = margin(t = 12, b = 24)
    ),
    
    axis.ticks.x.top = element_blank(),
    
    axis.text.y = element_text(
      face = "bold",
      size = 12,
      color = "#34434D"
    ),
    
    axis.ticks.y = element_blank(),
    
    panel.grid = element_blank(),
    
    legend.position = "none",
    
    plot.caption = element_text(
      size = 9,
      color = "grey45",
      hjust = 0,
      lineheight = 1.15,
      margin = margin(t = 12)
    ),
    
    plot.margin = margin(
      22, 30, 20, 20
    )
  )

# Save the consolidated scoreboard.

ggsave(
  filename = file.path(
    out_dir,
    "21_category_scoreboard.png"
  ),
  plot = p1,
  width = 17,
  height = 8.2,
  dpi = 300,
  bg = "white"
)

ggsave(
  filename = file.path(
    out_dir,
    "21_category_scoreboard.pdf"
  ),
  plot = p1,
  width = 17,
  height = 8.2,
  bg = "white"
)

# ------------------------------------------------------------
# 12. METHODOLOGY SNAPSHOT
# ------------------------------------------------------------

notes <- c(
  "RANDSTAD LIVING INDEX",
  "FINAL FIVE-CATEGORY METHODOLOGY",
  "",
  "1. Walkable Access — 20%",
  "2. Housing Affordability — 20%",
  "3. Public Transportation — 20%",
  "4. Social & Cultural Access — 20%",
  "5. Family Services — 20%",
  "",
  "Five ranked municipalities:",
  paste(cities, collapse = ", "),
  "Amsterdam is an unscored benchmark.",
  "",
  "CBS ACCESSIBILITY:",
  "Rank each selected population-weighted",
  "amenity distance from 1 to 5.",
  "Average indicator ranks within a category.",
  "Break ties using mean raw amenity distance.",
  "",
  "HOUSING:",
  "Average 2024 sold-home transaction price",
  "divided by median disposable household income.",
  "Lowest ratio is ranked first.",
  "",
  "TRANSIT:",
  "Existing Script 19 category ranking.",
  "Frequent-stop accessibility: 40%.",
  "Stop-level service intensity: 40%.",
  "Off-peak availability: 20%.",
  "",
  "FINAL RANK:",
  "Mean of the five category positions.",
  "Lowest mean wins.",
  "Ties resolved by first-place finishes,",
  "then second-place, then third-place,",
  "then alphabetically.",
  "",
  "All five category weights are equal.",
  "No 0-100 or out-of-10 quality scores.",
  "",
  "LIMITATIONS:",
  "2024 CBS data and 2027 transit schedules.",
  "Accessibility measures are proxies.",
  "Transit uses neighborhood representative points",
  "and stop-level scheduled departure rates.",
  "Category ranks are comparative, not absolute.",
  "See METHODOLOGY.md and SOURCES.md."
)

writeLines(
  notes,
  file.path(
    out_dir,
    "21_methodology_snapshot.txt"
  )
)

# ------------------------------------------------------------
# 13. FINAL CHECKS
# ------------------------------------------------------------

stopifnot(
  nrow(scores) == 5,
  identical(scores$final_rank, 1:5),
  all(is.finite(scores$mean_category_rank)),
  nrow(long) == 30,
  all(long$tile_rank %in% 1:5)
)

# ------------------------------------------------------------
# 14. REMOVE OBSOLETE OVERALL RANKING GRAPHICS
# ------------------------------------------------------------

# These are no longer needed because the overall
# ranking is integrated into the consolidated chart.
#
# Only these two named files are removed.
# No GIS maps or analytical CSVs are touched.

obsolete_files <- file.path(
  out_dir,
  c(
    "21_overall_ranking.png",
    "21_overall_ranking.pdf"
  )
)

existing_obsolete <- obsolete_files[
  file.exists(obsolete_files)
]

if (length(existing_obsolete) > 0) {
  
  removed <- file.remove(existing_obsolete)
  
  if (!all(removed)) {
    warning(
      "Could not remove all obsolete ranking graphics."
    )
  }
  
  cat(
    "\nRemoved obsolete graphics:\n",
    paste(
      basename(existing_obsolete[removed]),
      collapse = "\n"
    ),
    "\n"
  )
}

# ------------------------------------------------------------
# 15. FINAL OUTPUT
# ------------------------------------------------------------

cat("\n========================================\n")
cat("FINAL FIVE-CATEGORY RESULTS\n")
cat("========================================\n")

print(
  scores[
    ,
    c(
      "final_rank",
      "city",
      categories,
      "mean_category_rank",
      "sensitivity_rank_range"
    )
  ],
  row.names = FALSE
)

cat("\n=== CATEGORY TIEBREAKERS ===\n")

print(
  tiebreak_audit,
  row.names = FALSE
)

cat("\n========================================\n")
cat("SCRIPT 21 COMPLETE\n")
cat("========================================\n")

cat("\nAll outputs saved in:\n")
cat(normalizePath(out_dir), "\n")

cat("\nFinal consolidated scoreboard:\n")
cat("  21_category_scoreboard.png\n")
cat("  21_category_scoreboard.pdf\n")

cat("\nNo existing GIS maps were overwritten.\n")
cat("All analytical CSV exports were regenerated.\n")

print(p1)
