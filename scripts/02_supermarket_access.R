
# ============================================================
# RANDSTAD LIVING INDEX
# 02 - SUPERMARKET CITY CALCULATIONS
#
# One verified CSV. ZERO plots.
# ============================================================

source("scripts/01_audit_cbs_exports.R")

geo <- rli_load()

results <- rli_summary(
  geo$buurten,
  geo$gemeenten,
  c(
    "Large supermarkets" =
      unname(rli_fields["Supermarkets"])
  )
)

results <- results[
  order(results$estimated_km),
]

write.csv(
  results,
  "outputs/supermarket_city_comparison_2024.csv",
  row.names = FALSE
)

cat(
  "Supermarket calculations saved.",
  "No figure created.\n"
)
