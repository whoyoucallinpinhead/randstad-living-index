
# ============================================================
# RANDSTAD LIVING INDEX
# 04 - WALKABLE ACCESS
#
# ONE four-indicator chart.
# ONE six-city GP accessibility-gap map.
# ONE GP analytical GeoPackage.
# ============================================================

source("scripts/01_audit_cbs_exports.R")

geo <- rli_load()

b <- geo$buurten
g <- geo$gemeenten

# 1. FOUR DAILY-NEEDS INDICATORS ------------------------------

indicators <- setNames(
  unname(rli_fields[c(
    "Supermarkets",
    "Daily_shops",
    "GP",
    "Pharmacies"
  )]),
  c(
    "Large supermarkets",
    "Other daily-goods shops",
    "GP practices",
    "Pharmacies"
  )
)

# 2. GENERATE THE SINGLE EVERYDAY ACCESS CHART ---------------

walkable_results <- rli_category(
  geo = geo,
  indicators = indicators,
  
  csv_file = "outputs/walkable_access_2024.csv",
  
  png_file =
    "outputs/figures/walkable_access_2024.png",
  
  title = "Everyday access across the Randstad",
  
  subtitle = paste(
    "Population-weighted neighborhood distances",
    "to four daily necessities | CBS 2024"
  ),
  
  caption = paste0(
    "Source: CBS Wijk- en Buurtkaart 2024 v3. ",
    "Amsterdam is an unscored benchmark.\n",
    "Estimates use rounded buurt observations. ",
    "Other daily-goods shops include specialty retail.\n",
    "Proximity does not measure pedestrian quality."
  ),
  
  x_title = "Road-network distance (km) | Lower = closer",
  
  ncol = 2,
  width = 14,
  height = 9
)

# 3. CALCULATE GP ACCESS GAPS ---------------------------------

gp_field <- unname(rli_fields["GP"])

population <- as.numeric(b$aantal_inwoners)
neighborhood_gp <- as.numeric(b[[gp_field]])

city_index <- match(
  b$gemeentecode,
  g$gemeentecode
)

stopifnot(!anyNA(city_index))

city_gp <- as.numeric(
  g[[gp_field]][city_index]
)

valid <- rli_valid(
  population,
  neighborhood_gp
) &
  is.finite(city_gp) &
  city_gp >= 0 &
  !(city_gp %in% rli_missing)

gp_gap <- neighborhood_gp - city_gp
gp_gap[!valid] <- NA_real_

# Negative = closer than municipality mean.
# Positive = farther than municipality mean.

# 4. SAVE THE QGIS ANALYTICAL LAYER ----------------------------

gp_layer <- b[, c(
  "buurtcode",
  "gemeentecode",
  "aantal_inwoners",
  gp_field
)]

gp_layer$city_gp_km <- city_gp
gp_layer$gp_gap_km <- gp_gap

st_write(
  gp_layer,
  "data/processed/gp_access_gap_2024.gpkg",
  delete_dsn = TRUE,
  quiet = TRUE
)

# 5. GENERATE THE SINGLE GP ACCESS GAP MAP -------------------

gp_gap_map <- rli_make_map(
  b = b,
  g = g,
  values = gp_gap,
  
  breaks = c(
    -Inf, -0.5, -0.15, 0.15, 0.5, Inf
  ),
  
  labels = c(
    "0.5+ km closer",
    "0.15–0.5 km closer",
    "Near city mean",
    "0.15–0.5 km farther",
    "0.5+ km farther"
  ),
  
  colors = c(
    "#1A9850",
    "#91CF60",
    "#F7F7F7",
    "#FDAE61",
    "#D73027"
  ),
  
  title = "Unequal access to GP practices",
  
  subtitle = paste(
    "Neighborhood GP distance relative to",
    "its municipality's average | CBS 2024"
  ),
  
  caption = paste0(
    "Source: CBS Wijk- en Buurtkaart 2024 v3. ",
    "Green = closer than city mean; red = farther.\n",
    "Gray = no usable data. Municipality means",
    " are published to 0.1 km.\n",
    "Relative proximity does not measure healthcare",
    " capacity, quality or patient registration."
  ),
  
  filename = "outputs/maps/gp_access_gap_2024.png",
  
  legend_title = "Difference from city GP mean"
)

cat("Everyday Access chart and GP gap map complete.\n")
