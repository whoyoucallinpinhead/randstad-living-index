
# ============================================================
# RANDSTAD LIVING INDEX
# 05 - HOUSING AFFORDABILITY
#
# CBS 83625NED: 2024 home sale prices.
# CBS 86380NED: 2024 household income.
#
# ONE housing chart. No additional plots.
# ============================================================

source("scripts/01_audit_cbs_exports.R")

if (!requireNamespace("jsonlite", quietly = TRUE)) {
  stop("Install jsonlite using install.packages('jsonlite')")
}

cities <- rli_cities
period <- "2024JJ00"
raw_dir <- "data/raw/CBS_Housing_Income"

dir.create(
  raw_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

# 1. CBS API READER -------------------------------------------

cbs_read <- function(table_id, endpoint, filter = NULL) {
  
  url <- paste0(
    "https://datasets.cbs.nl/odata/v1/CBS/",
    table_id, "/", endpoint
  )
  
  if (!is.null(filter)) {
    url <- paste0(
      url,
      "?$filter=",
      utils::URLencode(filter, reserved = TRUE)
    )
  }
  
  pages <- list()
  
  repeat {
    response <- jsonlite::fromJSON(url)
    
    if (is.null(response$value)) {
      stop("CBS returned no data: ", url)
    }
    
    pages[[length(pages) + 1L]] <-
      as.data.frame(response$value)
    
    url <- response[["@odata.nextLink"]]
    
    if (
      is.null(url) ||
      length(url) == 0 ||
      is.na(url) ||
      !nzchar(url)
    ) {
      break
    }
  }
  
  do.call(rbind, pages)
}

# 2. SOURCE METADATA CACHE ------------------------------------

cbs_metadata <- function(table_id, endpoint) {
  
  path <- file.path(
    raw_dir,
    paste0("CBS_", table_id, "_", endpoint, ".csv")
  )
  
  if (file.exists(path)) {
    return(read.csv(path, stringsAsFactors = FALSE))
  }
  
  result <- cbs_read(table_id, endpoint)
  
  write.csv(result, path, row.names = FALSE)
  result
}

# 3. IDENTIFY AN UNAMBIGUOUS CBS CODE -------------------------

cbs_code <- function(metadata, matcher, description) {
  
  stopifnot(
    all(c("Identifier", "Title") %in% names(metadata))
  )
  
  found <- metadata[
    matcher(metadata$Title),
    ,
    drop = FALSE
  ]
  
  if (nrow(found) != 1) {
    print(found[, c("Identifier", "Title"), drop = FALSE])
    stop("Ambiguous CBS selection: ", description)
  }
  
  as.character(found$Identifier[1])
}

# 4. LOAD OR DOWNLOAD SIX-CITY DATA --------------------------

cbs_extract <- function(
    table_id, measure_id, extra = list()
) {
  
  meta <- cbs_metadata(table_id, "MeasureCodes")
  
  measure_row <- meta[
    meta$Identifier == measure_id,
    ,
    drop = FALSE
  ]
  
  stopifnot(nrow(measure_row) == 1)
  
  cache <- file.path(
    raw_dir,
    paste0(
      "CBS_", table_id, "_2024_six_cities.csv"
    )
  )
  
  if (file.exists(cache)) {
    
    obs <- read.csv(
      cache,
      stringsAsFactors = FALSE
    )
    
  } else {
    
    region_filter <- paste(
      sprintf("RegioS eq '%s'", names(cities)),
      collapse = " or "
    )
    
    conditions <- c(
      sprintf("Perioden eq '%s'", period),
      paste0("(", region_filter, ")"),
      sprintf("Measure eq '%s'", measure_id)
    )
    
    for (dimension in names(extra)) {
      conditions <- c(
        conditions,
        sprintf(
          "%s eq '%s'",
          dimension,
          extra[[dimension]]
        )
      )
    }
    
    obs <- cbs_read(
      table_id,
      "Observations",
      filter = paste(conditions, collapse = " and ")
    )
    
    obs$measure_title <- as.character(
      measure_row$Title[1]
    )
    obs$measure_unit <- as.character(
      measure_row$Unit[1]
    )
    obs$source_table <- table_id
  }
  
  required <- c(
    "RegioS", "Perioden", "Measure",
    "Value", "measure_title", "measure_unit"
  )
  
  stopifnot(all(required %in% names(obs)))
  
  obs$RegioS <- trimws(obs$RegioS)
  
  obs <- obs[
    obs$RegioS %in% names(cities),
    ,
    drop = FALSE
  ]
  
  stopifnot(
    nrow(obs) == 6,
    setequal(obs$RegioS, names(cities)),
    !anyDuplicated(obs$RegioS),
    all(obs$Perioden == period),
    all(obs$Measure == measure_id),
    all(obs$measure_title == measure_row$Title[1]),
    all(obs$measure_unit == measure_row$Unit[1])
  )
  
  for (dimension in names(extra)) {
    stopifnot(
      dimension %in% names(obs),
      all(as.character(obs[[dimension]]) == extra[[dimension]])
    )
  }
  
  if ("ValueAttribute" %in% names(obs)) {
    attributes <- as.character(obs$ValueAttribute)
    
    acceptable <- is.na(attributes) |
      attributes %in% c(
        "", "None", "none", "Geen", "geen"
      )
    
    stopifnot(all(acceptable))
  }
  
  obs$value_numeric <- suppressWarnings(
    as.numeric(obs$Value)
  )
  
  stopifnot(
    all(is.finite(obs$value_numeric)),
    all(obs$value_numeric > 0)
  )
  
  write.csv(obs, cache, row.names = FALSE)
  
  obs
}

# 5. GET 2024 HOME SALE PRICES -------------------------------

price_meta <- cbs_metadata(
  "83625NED",
  "MeasureCodes"
)

price_id <- cbs_code(
  price_meta,
  function(x) {
    grepl(
      "gemiddelde verkoopprijs",
      x,
      ignore.case = TRUE
    )
  },
  "Average home sale price"
)

price <- cbs_extract(
  "83625NED",
  price_id
)

# 6. GET 2024 DISPOSABLE HOUSEHOLD INCOME --------------------

income_table <- "86380NED"

pop_meta <- cbs_metadata(
  income_table,
  "PopulatieCodes"
)

kind_meta <- cbs_metadata(
  income_table,
  "KenmerkenVanHuishoudensCodes"
)

income_meta <- cbs_metadata(
  income_table,
  "MeasureCodes"
)

pop_id <- cbs_code(
  pop_meta,
  function(x) {
    grepl(
      "particuliere huishoudens",
      x, ignore.case = TRUE
    ) &
      grepl(
        "excl|exclusief",
        x, ignore.case = TRUE
      ) &
      grepl(
        "student",
        x, ignore.case = TRUE
      )
  },
  "Households excluding students"
)

kind_id <- cbs_code(
  kind_meta,
  function(x) {
    grepl(
      "^\\s*particuliere huishoudens\\s*$",
      x,
      ignore.case = TRUE
    )
  },
  "Private households"
)

income_id <- cbs_code(
  income_meta,
  function(x) {
    grepl(
      "mediaan besteedbaar inkomen",
      x,
      ignore.case = TRUE
    )
  },
  "Median disposable household income"
)

income <- cbs_extract(
  income_table,
  income_id,
  extra = list(
    Populatie = pop_id,
    KenmerkenVanHuishoudens = kind_id
  )
)

# 7. VERIFY MONETARY UNITS -----------------------------------

price_unit <- tolower(price$measure_unit[1])
income_unit <- tolower(income$measure_unit[1])

stopifnot(
  grepl("euro", price_unit),
  !grepl("1.?000|1000|duizend", price_unit),
  grepl("euro", income_unit),
  grepl("1.?000|1000|duizend", income_unit)
)

# 8. CALCULATE AFFORDABILITY PROXY ---------------------------

p_row <- match(names(cities), price$RegioS)
i_row <- match(names(cities), income$RegioS)

stopifnot(
  !anyNA(p_row),
  !anyNA(i_row)
)

housing <- data.frame(
  gemeentecode = names(cities),
  city = unname(cities),
  sale_price_eur = price$value_numeric[p_row],
  median_disposable_income_eur =
    income$value_numeric[i_row] * 1000,
  benchmark = names(cities) == "GM0363",
  year = 2024L,
  price_source = "CBS 83625NED",
  income_source = "CBS 86380NED"
)

housing$price_to_income <-
  housing$sale_price_eur /
  housing$median_disposable_income_eur

stopifnot(
  nrow(housing) == 6,
  all(is.finite(housing$price_to_income))
)

write.csv(
  housing,
  "outputs/housing_affordability_2024.csv",
  row.names = FALSE
)

# 9. PREPARE THREE METRICS -----------------------------------

chart_data <- rbind(
  
  data.frame(
    city = housing$city,
    benchmark = housing$benchmark,
    metric = "Home prices",
    value = housing$sale_price_eur / 1000,
    label = paste0(
      "€",
      round(housing$sale_price_eur / 1000),
      "k"
    )
  ),
  
  data.frame(
    city = housing$city,
    benchmark = housing$benchmark,
    metric = "Disposable income",
    value = housing$median_disposable_income_eur / 1000,
    label = paste0(
      "€",
      round(
        housing$median_disposable_income_eur / 1000,
        1
      ),
      "k"
    )
  ),
  
  data.frame(
    city = housing$city,
    benchmark = housing$benchmark,
    metric = "Price-to-income",
    value = housing$price_to_income,
    label = sprintf("%.1fx", housing$price_to_income)
  )
)

# Preserve the preferred affordability ranking order.
housing_order <- housing$city[
  order(housing$price_to_income)
]

# 10. SAVE EXACTLY ONE HOUSING CHART --------------------------

housing_chart <- rli_make_chart(
  data = chart_data,
  
  title = "Housing affordability across the Randstad",
  
  subtitle = paste(
    "Average home sale prices, median annual disposable",
    "household incomes and price-to-income ratios | 2024"
  ),
  
  caption = paste0(
    "Sources: CBS 83625NED and 86380NED. ",
    "Amsterdam is an unscored benchmark.\n",
    "Income excludes student households; ",
    "the income table uses 2026 municipality classifications.\n",
    "Price-to-income is a descriptive proxy, ",
    "not mortgage affordability. ",
    "Sold-home composition varies by city."
  ),
  
  filename =
    "outputs/figures/housing_affordability_2024.png",
  
  x_title =
    "Home prices and income: € thousands | Ratio: multiples",
  
  ncol = 3,
  width = 15,
  height = 7,
  city_order = housing_order
)

cat("Housing analysis and chart complete.\n")
