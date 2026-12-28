
# ============================================================
# RANDSTAD LIVING INDEX
# FINAL PUBLIC TRANSPORT FIGURE
#
# Presentation-only replacement.
# No transit values or rankings recalculated.
# ============================================================

library(ggplot2)

input <- "outputs/transit_final/19_final_transit_ranking.csv"
out <- "outputs/transit_final"

if (!file.exists(input)) {
  stop("Cannot find Script 19 results: ", input)
}

dir.create(out, recursive = TRUE, showWarnings = FALSE)

d <- read.csv(
  input,
  stringsAsFactors = FALSE,
  check.names = FALSE
)

required <- c(
  "city",
  "transit_rank",
  "accessibility",
  "service_intensity"
)

missing <- setdiff(required, names(d))

if (length(missing)) {
  stop(
    "Missing transit columns: ",
    paste(missing, collapse = ", "),
    "\nAvailable columns: ",
    paste(names(d), collapse = ", ")
  )
}

if (nrow(d) != 5 ||
    anyDuplicated(d$city) ||
    anyNA(d[required])) {
  stop("Unexpected or incomplete transit results.")
}

d <- d[order(d$transit_rank), ]

if (!identical(
  as.integer(d$transit_rank), 1:5
)) {
  stop("Transit positions must be 1 through 5.")
}

# The x-axis uses the original accessibility
# measurement, not a normalized index score.

if (any(d$accessibility < 0 |
        d$accessibility > 100)) {
  stop("Accessibility must be between 0 and 100.")
}

d$city <- factor(
  d$city,
  levels = rev(as.character(d$city))
)

d$access_label <- sprintf(
  "%.1f%%", d$accessibility
)

d$service_label <- sprintf(
  "%.2f", d$service_intensity
)

d$rank_label <- paste0(
  "#", d$transit_rank
)

# Place labels in dedicated columns to avoid
# overlapping dots and avoid clipping.
#
# Main measurement occupies x = 0 to 100.
# Separate text columns begin at 108.

p <- ggplot(d, aes(y = city)) +
  
  geom_segment(
    aes(
      x = 0,
      xend = accessibility,
      yend = city
    ),
    linewidth = 1.2,
    color = "#DCE8EC"
  ) +
  
  geom_point(
    aes(x = accessibility),
    size = 4.6,
    color = "#287E91"
  ) +
  
  geom_text(
    aes(
      x = accessibility - 2.2,
      label = access_label
    ),
    hjust = 1,
    fontface = "bold",
    size = 4.3,
    color = "#263B45"
  ) +
  
  geom_text(
    aes(
      x = 109,
      label = service_label
    ),
    fontface = "bold",
    size = 4.2,
    color = "#287E91"
  ) +
  
  geom_text(
    aes(
      x = 125,
      label = rank_label
    ),
    fontface = "bold",
    size = 4.5,
    color = "#263B45"
  ) +
  
  annotate(
    "text",
    x = 109,
    y = 5.65,
    label = "SERVICE",
    fontface = "bold",
    size = 3.5,
    color = "#647680"
  ) +
  
  annotate(
    "text",
    x = 125,
    y = 5.65,
    label = "RANK",
    fontface = "bold",
    size = 3.5,
    color = "#647680"
  ) +
  
  scale_x_continuous(
    limits = c(0, 132),
    breaks = seq(0, 100, 20),
    labels = function(x) paste0(x, "%"),
    expand = expansion(mult = c(0, 0))
  ) +
  
  scale_y_discrete(
    expand = expansion(add = c(0.55, 0.95))
  ) +
  
  coord_cartesian(clip = "off") +
  
  labs(
    title = "Public transport across the Randstad",
    subtitle = paste(
      "Frequent-stop accessibility and scheduled",
      "service | Five ranked cities | GTFS 2027"
    ),
    x = "Resident-weighted frequent-stop coverage within 500 m",
    y = NULL,
    caption = paste0(
      "SERVICE = scheduled stop-level departures",
      " per hour per 1,000 residents.\n",
      "Frequent = at least 4 departures/hour.",
      " Coverage averages three sampled periods.\n",
      "Distances use neighborhood representative",
      " points and straight-line buffers,",
      " not household walking routes.\n",
      "Source: processed GTFS 2027 and CBS 2024.",
      " Amsterdam is an unscored benchmark."
    )
  ) +
  
  theme_minimal(base_size = 13) +
  
  theme(
    plot.title = element_text(
      face = "bold",
      size = 22,
      color = "#263B45"
    ),
    plot.subtitle = element_text(
      size = 11.5,
      color = "#66757E",
      margin = margin(b = 18)
    ),
    axis.text.y = element_text(
      size = 13,
      face = "bold",
      color = "#263B45"
    ),
    axis.text.x = element_text(
      size = 10,
      color = "#66757E"
    ),
    axis.title.x = element_text(
      size = 11,
      margin = margin(t = 12)
    ),
    panel.grid.major.y = element_blank(),
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_line(
      color = "#E7EDF0",
      linewidth = 0.5
    ),
    plot.caption = element_text(
      size = 9,
      color = "#66757E",
      hjust = 0,
      lineheight = 1.3,
      margin = margin(t = 24)
    ),
    plot.margin = margin(22, 45, 25, 22)
  )

ggsave(
  file.path(out, "19_public_transport_clean.png"),
  p,
  width = 14,
  height = 8.2,
  dpi = 300,
  bg = "white"
)

ggsave(
  file.path(out, "19_public_transport_clean.pdf"),
  p,
  width = 14,
  height = 8.2,
  bg = "white"
)

print(p)

cat("\nTRANSIT FIGURE COMPLETE\n")
cat("Saved PNG and PDF to:\n")
cat(normalizePath(out), "\n")
cat("Original Script 19 results unchanged.\n")
