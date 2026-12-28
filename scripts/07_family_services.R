
# ============================================================
# RANDSTAD LIVING INDEX
# 07 - FAMILY SERVICES
#
# ONE three-indicator chart.
# No additional map or duplicate plot.
# ============================================================

source("scripts/01_audit_cbs_exports.R")

geo <- rli_load()

# 1. FAMILY SERVICES INDICATORS ------------------------------

indicators <- setNames(
  unname(rli_fields[c(
    "Childcare",
    "Primary",
    "Secondary"
  )]),
  c(
    "Childcare",
    "Primary schools",
    "Secondary schools"
  )
)

# 2. SAVE THE SINGLE FAMILY COMPARISON CHART ------------------

family_results <- rli_category(
  geo = geo,
  indicators = indicators,
  
  csv_file =
    "outputs/family_services_2024.csv",
  
  png_file =
    "outputs/figures/family_services_2024.png",
  
  title = "Family services across the Randstad",
  
  subtitle = paste(
    "Population-weighted distance to childcare",
    "and schools | CBS 2024"
  ),
  
  caption = paste0(
    "Source: CBS Wijk- en Buurtkaart 2024 v3. ",
    "Amsterdam is an unscored benchmark.\n",
    "Estimates use rounded neighborhood observations; ",
    "reference years may vary by indicator.\n",
    "Distances describe all residents, not just families ",
    "with children. Capacity and quality are not assessed."
  ),
  
  x_title = "Road-network distance (km) | Lower = closer",
  
  ncol = 3,
  width = 15,
  height = 7
)

cat("Family Services chart complete.\n")
