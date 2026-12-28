
# ============================================================
# RANDSTAD LIVING INDEX
# 06 - SOCIAL AND CULTURAL ACCESS
#
# ONE social/cultural chart.
# ONE six-city cafe accessibility map.
# ============================================================

source("scripts/01_audit_cbs_exports.R")

geo <- rli_load()

# 1. SIX SOCIAL AND CULTURAL INDICATORS -----------------------

indicators <- setNames(
  unname(rli_fields[c(
    "Cafes",
    "Restaurants",
    "Libraries",
    "Museums",
    "Cinemas",
    "Theater"
  )]),
  c(
    "Cafes",
    "Restaurants",
    "Libraries",
    "Museums",
    "Cinemas",
    "Performing arts"
  )
)

# 2. SAVE THE SINGLE SOCIAL COMPARISON CHART ------------------

social_results <- rli_category(
  geo = geo,
  indicators = indicators,
  
  csv_file =
    "outputs/social_cultural_access_2024.csv",
  
  png_file =
    "outputs/figures/social_cultural_access_2024.png",
  
  title = "Social and cultural access across the Randstad",
  
  subtitle = paste(
    "Population-weighted road-network distances",
    "to six types of amenities | CBS 2024"
  ),
  
  caption = paste0(
    "Source: CBS Wijk- en Buurtkaart 2024 v3. ",
    "Amsterdam is an unscored benchmark.\n",
    "Distances are estimated from rounded",
    " neighborhood measurements.\n",
    "Proximity does not measure venue quality,",
    " choice, opening hours or nightlife."
  ),
  
  x_title = "Road-network distance (km) | Lower = closer",
  
  ncol = 3,
  width = 15,
  height = 10
)

# 3. PREPARE VALID CAFE DISTANCES -----------------------------

cafe_values <- rli_distances(
  geo$buurten,
  unname(rli_fields["Cafes"])
)

# 4. SAVE THE SINGLE SIX-CITY CAFE MAP ------------------------

cafe_map <- rli_make_map(
  b = geo$buurten,
  g = geo$gemeenten,
  values = cafe_values,
  
  breaks = c(
    -Inf, 0.25, 0.5, 1, 2, 3, Inf
  ),
  
  labels = c(
    "0–0.25 km",
    "0.25–0.5 km",
    "0.5–1 km",
    "1–2 km",
    "2–3 km",
    "Over 3 km"
  ),
  
  colors = c(
    "#1A9850",
    "#66BD63",
    "#D9EF8B",
    "#FEE08B",
    "#FDAE61",
    "#D73027"
  ),
  
  title = "Cafe accessibility in the Randstad",
  
  subtitle = paste(
    "Neighborhood road-network distance",
    "to the nearest cafe-type establishment | CBS 2024"
  ),
  
  caption = paste0(
    "Source: CBS Wijk- en Buurtkaart 2024 v3. ",
    "Green = closer; red = farther.\n",
    "Gray = unavailable/no recorded residents. ",
    "Amsterdam is an unscored benchmark.\n",
    "Cafe proximity does not measure nightlife",
    " hours, venue quality or choice."
  ),
  
  filename = "outputs/maps/cafe_access_2024.png",
  
  legend_title = "Distance to cafe"
)

cat("Social comparison and cafe map complete.\n")
