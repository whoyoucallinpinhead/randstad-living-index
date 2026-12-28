
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 14 — COMPLETE SCOREBOARD DATA AUDIT
#
# Purpose:
# Identify existing datasets, inspect city-level indicators,
# examine data quality, and prepare for composite scoring.
#
# READ-ONLY: Does not overwrite or modify project files.
# ============================================================

cat("\n")
cat("====================================================\n")
cat("       RANDSTAD LIVING INDEX — DATA AUDIT\n")
cat("====================================================\n")

# ------------------------------------------------------------
# 1. PROJECT DIRECTORY
# ------------------------------------------------------------

cat("\n=== 1. PROJECT DIRECTORY ===\n")
cat(getwd(), "\n")

# ------------------------------------------------------------
# 2. INVENTORY OF EXISTING DATASETS
# ------------------------------------------------------------

cat("\n=== 2. AVAILABLE PROJECT FILES ===\n")

folders <- c(
  "data/processed",
  "outputs/final datasets",
  "outputs/quality control",
  "scripts"
)

for (folder in folders) {
  
  cat("\nFOLDER:", folder, "\n")
  
  if (!dir.exists(folder)) {
    cat("Not found\n")
    next
  }
  
  files <- list.files(
    folder,
    full.names = FALSE,
    recursive = FALSE
  )
  
  files <- files[
    grepl("\\.(csv|rds|xlsx|R|r)$", files)
  ]
  
  print(files)
}

# ------------------------------------------------------------
# 3. LOAD EXISTING FINAL DATASETS
# ------------------------------------------------------------

cat("\n=== 3. LOADING FINAL ANALYSIS DATASETS ===\n")

data_dir <- "outputs/final datasets"

dataset_files <- c(
  "walkable_access_2024.csv",
  "housing_affordability_2024.csv",
  "family_services_2024.csv",
  "rail_access_2024.csv",
  "social_cultural_access_2024.csv",
  "cbs_2024_all_fields.csv"
)

datasets <- list()

for (filename in dataset_files) {
  
  path <- file.path(data_dir, filename)
  
  if (!file.exists(path)) {
    cat("MISSING:", filename, "\n")
    next
  }
  
  df <- tryCatch(
    read.csv(
      path,
      stringsAsFactors = FALSE,
      check.names = FALSE
    ),
    error = function(e) {
      cat("ERROR reading", filename, ":", conditionMessage(e), "\n")
      NULL
    }
  )
  
  if (is.null(df)) next
  
  key <- sub("\\.csv$", "", filename)
  
  datasets[[key]] <- df
  
  cat(
    "LOADED:", filename,
    "| Rows:", nrow(df),
    "| Columns:", ncol(df),
    "\n"
  )
}

# ------------------------------------------------------------
# 4. DISPLAY ACTUAL CITY-LEVEL VALUES
# ------------------------------------------------------------

cat("\n=== 4. CITY-LEVEL INDICATOR VALUES ===\n")

analysis_tables <- c(
  "walkable_access_2024",
  "housing_affordability_2024",
  "family_services_2024",
  "rail_access_2024",
  "social_cultural_access_2024"
)

for (name in analysis_tables) {
  
  cat("\n")
  cat("====================================================\n")
  cat("DATASET:", name, "\n")
  cat("====================================================\n")
  
  df <- datasets[[name]]
  
  if (is.null(df)) {
    cat("Dataset unavailable\n")
    next
  }
  
  cat("\nCOLUMN NAMES:\n")
  print(names(df))
  
  cat("\nCITY VALUES:\n")
  
  print(
    as.data.frame(df),
    row.names = FALSE,
    max = 100
  )
}

# ------------------------------------------------------------
# 5. CHECK MISSING VALUES
# ------------------------------------------------------------

cat("\n=== 5. MISSING DATA CHECK ===\n")

for (name in names(datasets)) {
  
  df <- datasets[[name]]
  
  missing_counts <- colSums(is.na(df))
  
  missing_counts <- missing_counts[
    missing_counts > 0
  ]
  
  cat("\nDATASET:", name, "\n")
  
  if (length(missing_counts) == 0) {
    cat("No NA values detected\n")
  } else {
    print(
      head(
        sort(missing_counts, decreasing = TRUE),
        20
      )
    )
  }
}

# ------------------------------------------------------------
# 6. TRANSIT DATA INVENTORY
# ------------------------------------------------------------

cat("\n=== 6. PUBLIC TRANSPORT DATA ===\n")

transit_files <- c(
  "data/processed/gtfs_stop_frequency_2027.csv",
  "outputs/quality control/gtfs_stop_frequency_summary_2027.csv",
  "outputs/quality control/gtfs_active_trips_summary_2027.csv"
)

for (path in transit_files) {
  
  cat("\nFILE:", path, "\n")
  
  if (!file.exists(path)) {
    cat("Not found\n")
    next
  }
  
  df <- tryCatch(
    read.csv(path, stringsAsFactors = FALSE),
    error = function(e) NULL
  )
  
  if (is.null(df)) {
    cat("Could not read file\n")
    next
  }
  
  cat("Rows:", nrow(df), "\n")
  cat("Columns:\n")
  print(names(df))
  
  cat("FIRST SIX ROWS:\n")
  print(head(df, 6), row.names = FALSE)
}

# ------------------------------------------------------------
# 7. IDENTIFY POTENTIAL ENVIRONMENTAL VARIABLES
# ------------------------------------------------------------

cat("\n=== 7. ENVIRONMENTAL INDICATOR SEARCH ===\n")

cbs <- datasets[["cbs_2024_all_fields"]]

if (!is.null(cbs)) {
  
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
      "afstand",
      "natuur",
      "milieu"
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
  
  cat("Potentially relevant CBS fields:\n")
  print(environmental_fields)
  
} else {
  cat("CBS dataset unavailable\n")
}

# ------------------------------------------------------------
# 8. EXISTING OBJECTS IN R MEMORY
# ------------------------------------------------------------

cat("\n=== 8. EXISTING CITY-LEVEL R OBJECTS ===\n")

object_names <- c(
  "walkable_results",
  "family_results",
  "rail_results",
  "social_results",
  "housing",
  "results"
)

for (name in object_names) {
  
  if (!exists(name, envir = .GlobalEnv)) {
    cat("\nNOT LOADED:", name, "\n")
    next
  }
  
  obj <- get(name, envir = .GlobalEnv)
  
  if (!is.data.frame(obj)) next
  
  cat("\nOBJECT:", name, "\n")
  cat("Rows:", nrow(obj), "\n")
  
  print(
    as.data.frame(obj),
    row.names = FALSE,
    max = 100
  )
}

# ------------------------------------------------------------
# 9. SCORING READINESS
# ------------------------------------------------------------

cat("\n=== 9. SCOREBOARD READINESS ===\n")

categories <- data.frame(
  category = c(
    "Walkability",
    "Affordability",
    "Public transportation",
    "Liveliness",
    "Sustainability"
  ),
  proposed_weight = rep(0.20, 5),
  primary_data = c(
    "Walkable access + CBS proximity",
    "Housing price-to-income",
    "Rail access + GTFS service",
    "Social/cultural + cafe access",
    "Environmental indicators pending"
  ),
  stringsAsFactors = FALSE
)

print(categories, row.names = FALSE)

cat("\nIMPORTANT:\n")
cat("No scores or rankings have been calculated.\n")
cat("Indicator selection and normalization remain pending.\n")
cat("Amsterdam remains an unscored benchmark.\n")

# ------------------------------------------------------------
# 10. COMPLETION
# ------------------------------------------------------------

cat("\n")
cat("====================================================\n")
cat("                 AUDIT COMPLETE\n")
cat("====================================================\n")
cat("Existing project files were not modified.\n")
cat("No rankings were generated.\n")
cat("Ready for indicator review and scoring design.\n")
