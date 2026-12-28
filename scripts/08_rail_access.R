
# ============================================================
# RANDSTAD LIVING INDEX
# 08 - RAIL ACCESSIBILITY
#
# ONE rail comparison chart.
# ONE six-city rail-station accessibility map.
# ============================================================

source("scripts/01_audit_cbs_exports.R")

geo <- rli_load()

# 1. RAIL ACCESS INDICATORS -----------------------------------

indicators <- setNames(
  unname(rli_fields[c(
    "Rail",
    "Interchange"
  )]),
  c(
    "Train stations",
    "Major interchanges"
  )
)

# 2. SAVE THE SINGLE RAIL COMPARISON CHART --------------------

rail_results <- rli_category(
  geo = geo,
  indicators = indicators,
  
  csv_file = "outputs/rail_access_2024.csv",
  
  png_file = "outputs/figures/rail_access_2024.png",
  
  title = "Rail accessibility across the Randstad",
  
  subtitle = paste(
    "Average road-network distance to railway stations",
    "and major interchange stations | CBS 2024"
  ),
  
  caption = paste0(
    "Source: CBS Wijk- en Buurtkaart 2024 v3. ",
    "Amsterdam is an unscored benchmark.\n",
    "Population-weighted estimates from rounded ",
    "neighborhood observations.\n",
    "Rail proximity does not measure service frequency, ",
    "travel time, buses, trams or reliability."
  ),
  
  x_title = "Road-network distance (km) | Lower = closer",
  
  ncol = 2,
  width = 14,
  height = 7
)

# 3. PREPARE VALID STATION DISTANCES --------------------------

rail_values <- rli_distances(
  geo$buurten,
  unname(rli_fields["Rail"])
)

# 4. SAVE THE SINGLE SIX-CITY STATION MAP --------------------

rail_map <- rli_make_map(
  b = geo$buurten,
  g = geo$gemeenten,
  values = rail_values,
  
  breaks = c(
    -Inf, 0.5, 1, 2, 3, 5, Inf
  ),
  
  labels = c(
    "0–0.5 km",
    "0.5–1 km",
    "1–2 km",
    "2–3 km",
    "3–5 km",
    "Over 5 km"
  ),
  
  colors = c(
    "#1A9850",
    "#66BD63",
    "#D9EF8B",
    "#FEE08B",
    "#FDAE61",
    "#D73027"
  ),
  
  title = "Rail-station accessibility in the Randstad",
  
  subtitle = paste(
    "Neighborhood road-network distance",
    "to the nearest train station | CBS 2024"
  ),
  
  caption = paste0(
    "Source: CBS Wijk- en Buurtkaart 2024 v3. ",
    "Green = closer; red = farther.\n",
    "Gray = no usable data. ",
    "Amsterdam is an unscored benchmark.\n",
    "Station proximity does not measure frequency, ",
    "travel time, bus/tram services or reliability."
  ),
  
  filename =
    "outputs/maps/rail_station_access_2024.png",
  
  legend_title = "Distance to train station"
)

cat("Rail comparison and station map complete.\n")
