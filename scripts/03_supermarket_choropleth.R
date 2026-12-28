
# ============================================================
# RANDSTAD LIVING INDEX
# 03 - SUPERMARKET ACCESSIBILITY MAP
#
# ONE six-city map. No standalone supermarket chart.
# ============================================================

source("scripts/01_audit_cbs_exports.R")

geo <- rli_load()

supermarket_values <- rli_distances(
  geo$buurten,
  unname(rli_fields["Supermarkets"])
)

supermarket_map <- rli_make_map(
  b = geo$buurten,
  g = geo$gemeenten,
  values = supermarket_values,
  
  breaks = c(
    -Inf, 0.5, 1, 1.5, 2, 3, Inf
  ),
  
  labels = c(
    "0–0.5 km",
    "0.5–1 km",
    "1–1.5 km",
    "1.5–2 km",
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
  
  title = "Supermarket accessibility in the Randstad",
  
  subtitle = paste(
    "Neighborhood road-network distance",
    "to the nearest large supermarket | CBS 2024"
  ),
  
  caption = paste0(
    "Source: CBS Wijk- en Buurtkaart 2024 v3. ",
    "Green = closer; red = farther.\n",
    "Gray = unavailable/no recorded residents. ",
    "Amsterdam is an unscored benchmark.\n",
    "Road-network proximity does not measure",
    " pedestrian-route quality."
  ),
  
  filename =
    "outputs/maps/supermarket_choropleth_2024.png",
  
  legend_title = "Distance to large supermarket"
)

cat("Supermarket map complete.\n")
