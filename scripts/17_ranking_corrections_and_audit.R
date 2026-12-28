
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 17 — RANKING CORRECTIONS + POPULATION AUDIT
#
# Input: Script 16 outputs
# Output: Whole-number category ranks and final positions
#
# Amsterdam remains an unranked benchmark.
# Transit and overall rankings remain provisional.
# ============================================================

options(scipen = 999, width = 160)

input_dir <- "outputs/scoreboard"
output_dir <- input_dir

required_files <- c(
  "16_all_indicators_and_ranks.csv",
  "16_category_rank_details.csv",
  "16_provisional_rank_scoreboard.csv"
)

for (f in required_files) {
  if (!file.exists(file.path(input_dir, f))) {
    stop("Missing Script 16 output: ", f)
  }
}

indicators <- read.csv(
  file.path(input_dir, required_files[1]),
  stringsAsFactors = FALSE
)

categories <- read.csv(
  file.path(input_dir, required_files[2]),
  stringsAsFactors = FALSE
)

old_scores <- read.csv(
  file.path(input_dir, required_files[3]),
  stringsAsFactors = FALSE
)

cities <- c(
  "Delft",
  "Den Haag",
  "Leiden",
  "Rotterdam",
  "Utrecht"
)

category_names <- c(
  "Walkability",
  "Affordability",
  "Public transportation",
  "Liveliness"
)

stopifnot(
  all(cities %in% old_scores$city),
  all(c("city", "category", "indicator",
        "raw_value", "selected",
        "benchmark", "indicator_rank") %in%
        names(indicators))
)

# ------------------------------------------------------------
# 1. RECOMPUTE CATEGORY RESULTS FROM INDICATOR DATA
# ------------------------------------------------------------

selected <- indicators[
  indicators$selected &
    !indicators$benchmark &
    indicators$category %in% category_names,
]

if (anyNA(selected$raw_value) ||
    anyNA(selected$indicator_rank)) {
  stop("Selected indicators contain missing values.")
}

# For each indicator, use its raw numerical value.
# All currently selected measures are lower-is-better.
if (!all(selected$better == "lower")) {
  stop("Unexpected indicator direction. Review manually.")
}

# Category ranks:
# Primary: mean indicator rank, lower wins.
# Tiebreaker: mean raw distance (km) for distance-based
# categories; for affordability, raw price/income ratio.
#
# This rule is provisional. Equal weighting of different
# amenities is a modeling choice, not a scientific fact.
#
# If primary AND secondary values are exactly equal,
# the alphabetical city name breaks the remaining tie.
# Such a tie is explicitly flagged in the audit.

result_list <- list()
tie_log <- data.frame(
  category = character(),
  city_a = character(),
  city_b = character(),
  mean_indicator_rank = numeric(),
  secondary_difference = numeric(),
  note = character(),
  stringsAsFactors = FALSE
)

for (cat_name in category_names) {
  
  x <- selected[selected$category == cat_name, ]
  
  expected_indicators <- unique(x$indicator)
  
  rows <- lapply(cities, function(ct) {
    
    y <- x[x$city == ct, ]
    
    if (!setequal(y$indicator, expected_indicators) ||
        nrow(y) != length(expected_indicators)) {
      stop("Incomplete indicator coverage: ", ct,
           " / ", cat_name)
    }
    
    data.frame(
      city = ct,
      category = cat_name,
      mean_indicator_rank = mean(y$indicator_rank),
      secondary_raw_mean = mean(y$raw_value),
      indicator_count = nrow(y),
      stringsAsFactors = FALSE
    )
  })
  
  z <- do.call(rbind, rows)
  
  z <- z[
    order(
      z$mean_indicator_rank,
      z$secondary_raw_mean,
      z$city
    ),
  ]
  
  z$category_rank <- seq_len(nrow(z))
  
  # Detect primary-rank ties and record how they
  # were resolved.
  for (i in seq_len(nrow(z) - 1)) {
    for (j in (i + 1):nrow(z)) {
      
      if (abs(z$mean_indicator_rank[i] -
              z$mean_indicator_rank[j]) < 1e-10) {
        
        difference <- abs(
          z$secondary_raw_mean[i] -
            z$secondary_raw_mean[j]
        )
        
        tie_log <- rbind(
          tie_log,
          data.frame(
            category = cat_name,
            city_a = z$city[i],
            city_b = z$city[j],
            mean_indicator_rank =
              z$mean_indicator_rank[i],
            secondary_difference = difference,
            note = if (difference < 1e-10) {
              "Exact secondary tie; alphabetical fallback"
            } else {
              "Resolved by raw-value secondary metric"
            }
          )
        )
      }
    }
  }
  
  result_list[[cat_name]] <- z
}

category_results <- do.call(rbind, result_list)
rownames(category_results) <- NULL

# ------------------------------------------------------------
# 2. BUILD WHOLE-NUMBER SCOREBOARD
# ------------------------------------------------------------

scoreboard <- data.frame(
  City = cities,
  stringsAsFactors = FALSE
)

column_names <- c(
  "Walkability",
  "Affordability",
  "Transit_rail_only",
  "Liveliness"
)

for (i in seq_along(category_names)) {
  
  z <- result_list[[category_names[i]]]
  
  scoreboard[[column_names[i]]] <-
    as.integer(
      z$category_rank[
        match(scoreboard$City, z$city)
      ]
    )
}

# Four categories currently available.
# Equal weight per category.
#
# This is a provisional average rank, not an
# absolute quality score.

scoreboard$Calculation_mean_rank <- rowMeans(
  scoreboard[column_names]
)

# Overall tiebreaker:
# 1. Lower average category rank
# 2. More first-place category finishes
# 3. More second-place category finishes
# 4. Alphabetical order as final deterministic fallback
#
# The tie-breaker is transparent and deterministic.

scoreboard$First_place_categories <- rowSums(
  scoreboard[column_names] == 1
)

scoreboard$Second_place_categories <- rowSums(
  scoreboard[column_names] == 2
)

scoreboard <- scoreboard[
  order(
    scoreboard$Calculation_mean_rank,
    -scoreboard$First_place_categories,
    -scoreboard$Second_place_categories,
    scoreboard$City
  ),
]

scoreboard$Final_rank_provisional <- seq_len(
  nrow(scoreboard)
)

# Put final rank first.
scoreboard <- scoreboard[
  ,
  c(
    "Final_rank_provisional",
    "City",
    column_names,
    "Calculation_mean_rank",
    "First_place_categories",
    "Second_place_categories"
  )
]

rownames(scoreboard) <- NULL

# Confirm whole-number, unique ranks.
for (col in c(
  column_names,
  "Final_rank_provisional"
)) {
  stopifnot(
    identical(
      sort(as.integer(scoreboard[[col]])),
      1:5
    )
  )
}

# ------------------------------------------------------------
# 3. WALKABILITY RAW-DISTANCE CHECK
# ------------------------------------------------------------

walk <- selected[
  selected$category == "Walkability",
]

walk_summary <- aggregate(
  raw_value ~ city,
  data = walk,
  FUN = mean
)

names(walk_summary)[2] <- "mean_amenity_distance_km"

walk_summary$mean_amenity_distance_m <-
  walk_summary$mean_amenity_distance_km * 1000

walk_summary <- walk_summary[
  order(walk_summary$mean_amenity_distance_km),
]

cat("\n=== WALKABILITY RAW DISTANCES ===\n")
print(walk_summary, row.names = FALSE)

cat("\nIMPORTANT:\n")
cat("These are averages of four amenity distances.\n")
cat("They are not pedestrian-network distances.\n")
cat("A small difference does not establish a\n")
cat("meaningful difference in overall walkability.\n")

# ------------------------------------------------------------
# 4. POPULATION-WEIGHTING AUDIT
# ------------------------------------------------------------

# Aggregated municipal CSVs do NOT contain the
# neighborhood-level weights needed to independently
# verify the original population-weighting formula.
#
# Therefore we inspect available source scripts and
# record what can and cannot be verified.
#
# A text search is not proof of correct implementation.

script_dir <- "scripts"

script_files <- if (dir.exists(script_dir)) {
  list.files(
    script_dir,
    pattern = "\\.[Rr]$",
    full.names = TRUE
  )
} else {
  character(0)
}

script_files <- script_files[
  !grepl(
    "^(16_|17_)",
    basename(script_files)
  )
]

audit <- data.frame(
  script = character(),
  population_terms_found = logical(),
  weighting_terms_found = logical(),
  matching_lines = character(),
  stringsAsFactors = FALSE
)

population_pattern <- paste(
  c(
    "population",
    "inwoner",
    "aantal_inw",
    "bevolking",
    "pop_weight",
    "pop_2024"
  ),
  collapse = "|"
)

weight_pattern <- paste(
  c(
    "weighted.mean",
    "weighted_mean",
    "sum\\(",
    "weight",
    "weging",
    "gewogen"
  ),
  collapse = "|"
)

for (f in script_files) {
  
  lines <- tryCatch(
    readLines(f, warn = FALSE),
    error = function(e) character(0)
  )
  
  pop_hits <- grep(
    population_pattern,
    lines,
    ignore.case = TRUE
  )
  
  weight_hits <- grep(
    weight_pattern,
    lines,
    ignore.case = TRUE
  )
  
  hits <- sort(unique(c(pop_hits, weight_hits)))
  
  if (length(hits) > 0) {
    
    preview <- paste(
      paste0(
        hits[seq_len(min(8, length(hits)))],
        ": ",
        trimws(
          lines[hits[seq_len(
            min(8, length(hits))
          )]]
        )
      ),
      collapse = " | "
    )
    
    audit <- rbind(
      audit,
      data.frame(
        script = basename(f),
        population_terms_found =
          length(pop_hits) > 0,
        weighting_terms_found =
          length(weight_hits) > 0,
        matching_lines = preview,
        stringsAsFactors = FALSE
      )
    )
  }
}

# Inspect Rotterdam's municipal-level coverage
# from Script 16, without confusing coverage with
# proof of correct population weighting.

rotterdam_coverage <- indicators[
  indicators$city == "Rotterdam" &
    !is.na(indicators$coverage_pct),
  c(
    "category",
    "indicator",
    "coverage_pct"
  )
]

# A population-weighted aggregation normally uses
# sum(neighborhood_population * neighborhood_value) /
# sum(neighborhood_population)
#
# with appropriate treatment of missing values.
#
# This script cannot reconstruct that calculation
# without neighborhood-level inputs and original code.

audit_notes <- c(
  "ROTTERDAM POPULATION-WEIGHTING AUDIT",
  "",
  "Status: NOT YET INDEPENDENTLY VERIFIED",
  "",
  "The municipal-level input CSVs contain estimated",
  "accessibility values and reported coverage.",
  "They do not contain the underlying neighborhood",
  "populations or all intermediate calculations.",
  "",
  "Source-code keyword matches are diagnostic only.",
  "They do not prove the weighting was implemented",
  "correctly.",
  "",
  "Required verification:",
  "1. Locate original neighborhood aggregation code.",
  "2. Confirm the population field and reference year.",
  "3. Confirm positive population weights were used.",
  "4. Confirm zero-population areas contribute zero.",
  "5. Confirm missing observations are handled properly.",
  "6. Recompute Rotterdam from neighborhood-level data.",
  "7. Compare with saved municipal-level values.",
  "",
  "Important distinction:",
  "Population-weighted resident accessibility is not",
  "the same as accessibility per square kilometer.",
  "",
  "Do not claim the Rotterdam port has been verified",
  "as excluded until the original code is checked."
)

# ------------------------------------------------------------
# 5. EXPORT
# ------------------------------------------------------------

write.csv(
  scoreboard,
  file.path(
    output_dir,
    "17_corrected_scoreboard.csv"
  ),
  row.names = FALSE
)

write.csv(
  category_results,
  file.path(
    output_dir,
    "17_category_ranking_details.csv"
  ),
  row.names = FALSE
)

write.csv(
  tie_log,
  file.path(
    output_dir,
    "17_tiebreaker_audit.csv"
  ),
  row.names = FALSE
)

write.csv(
  walk_summary,
  file.path(
    output_dir,
    "17_walkability_raw_distance_check.csv"
  ),
  row.names = FALSE
)

write.csv(
  audit,
  file.path(
    output_dir,
    "17_population_weighting_script_audit.csv"
  ),
  row.names = FALSE
)

write.csv(
  rotterdam_coverage,
  file.path(
    output_dir,
    "17_rotterdam_population_coverage.csv"
  ),
  row.names = FALSE
)

writeLines(
  audit_notes,
  file.path(
    output_dir,
    "17_population_weighting_audit_notes.txt"
  )
)

# ------------------------------------------------------------
# 6. CONSOLE SUMMARY
# ------------------------------------------------------------

cat("\n")
cat("============================================\n")
cat("SCRIPT 17 — CORRECTED SCOREBOARD\n")
cat("============================================\n")

print(
  scoreboard[
    ,
    c(
      "Final_rank_provisional",
      "City",
      column_names
    )
  ],
  row.names = FALSE
)

cat("\n=== CATEGORY TIEBREAKERS ===\n")
print(tie_log, row.names = FALSE)

cat("\n=== POPULATION-WEIGHTING SOURCE AUDIT ===\n")
print(
  audit[
    ,
    c(
      "script",
      "population_terms_found",
      "weighting_terms_found"
    )
  ],
  row.names = FALSE
)

cat("\nWARNING:\n")
cat("Population weighting is not independently\n")
cat("verified by this script.\n")
cat("Review source-code matches before making\n")
cat("claims about Rotterdam's port areas.\n")

cat("\nTransit: PROVISIONAL, rail only.\n")
cat("Sustainability: NOT YET INCLUDED.\n")
cat("Overall rank: PROVISIONAL.\n")

cat("\nFiles saved in:\n")
cat(normalizePath(output_dir), "\n")

cat("\nSCRIPT 17 COMPLETE.\n")
