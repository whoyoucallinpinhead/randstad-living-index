
# ============================================================
# RANDSTAD LIVING INDEX | GIS + R
# SCRIPT 22 — CITY PROFILES PREVIEW
#
# Approved five-city ranking graphic + grid-based footer.
#
# INPUT:
#   outputs/final_scoreboard/21_final_city_scoreboard.csv
#
# OUTPUTS:
#   outputs/figure22_preview/22_city_profiles_preview.png
#   outputs/figure22_preview/22_city_profiles_preview.pdf
#   outputs/figure22_preview/22_city_strengths_tradeoffs.csv
#
# Existing final_scoreboard files are not modified.
# ============================================================

cat("\n=== START FIGURE 22 PREVIEW ===\n")

# ------------------------------------------------------------
# 1. PACKAGES AND PROJECT PATHS
# ------------------------------------------------------------

required_packages <- c("ggplot2", "grid")

missing_packages <- required_packages[
  !vapply(
    required_packages,
    requireNamespace,
    logical(1),
    quietly = TRUE
  )
]

if (length(missing_packages) > 0) {
  stop(
    "Missing packages: ",
    paste(missing_packages, collapse = ", ")
  )
}

library(ggplot2)
library(grid)

options(scipen = 999)

input_file <- file.path(
  "outputs",
  "final_scoreboard",
  "21_final_city_scoreboard.csv"
)

out_dir <- file.path(
  "outputs",
  "figure22_preview"
)

if (!file.exists(input_file)) {
  stop("Missing Script 21 scoreboard: ", input_file)
}

dir.create(
  out_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

# ------------------------------------------------------------
# 2. READ AND VALIDATE FINAL RANKINGS
# ------------------------------------------------------------

scores <- read.csv(
  input_file,
  stringsAsFactors = FALSE,
  check.names = FALSE
)

categories <- c(
  "Walkable Access",
  "Housing Affordability",
  "Public Transportation",
  "Social & Cultural Access",
  "Family Services"
)

required_columns <- c(
  "city",
  "final_rank",
  "mean_category_rank",
  categories
)

missing_columns <- setdiff(
  required_columns,
  names(scores)
)

if (length(missing_columns) > 0) {
  stop(
    "Missing columns: ",
    paste(missing_columns, collapse = ", ")
  )
}

scores <- scores[
  order(scores$final_rank),
  ,
  drop = FALSE
]

rownames(scores) <- NULL

expected_cities <- c(
  "Den Haag",
  "Delft",
  "Rotterdam",
  "Utrecht",
  "Leiden"
)

stopifnot(
  nrow(scores) == 5,
  identical(scores$city, expected_cities),
  identical(as.integer(scores$final_rank), 1:5),
  all(is.finite(scores$mean_category_rank))
)

for (category in categories) {
  
  ranks <- as.integer(scores[[category]])
  
  stopifnot(
    !anyNA(ranks),
    identical(sort(ranks), 1:5)
  )
}

calculated_means <- rowMeans(
  scores[categories]
)

stopifnot(
  all(
    abs(
      calculated_means -
        scores$mean_category_rank
    ) < 0.000001
  )
)

expected_ranks <- matrix(
  c(
    1, 3, 1, 1, 1,
    3, 1, 5, 2, 2,
    2, 2, 3, 5, 3,
    5, 5, 2, 4, 4,
    4, 4, 4, 3, 5
  ),
  nrow = 5,
  ncol = 5,
  byrow = TRUE
)

actual_ranks <- as.matrix(
  scores[categories]
)

stopifnot(
  identical(dim(actual_ranks), dim(expected_ranks)),
  all(actual_ranks == expected_ranks)
)

cat("\nScoreboard validation: PASS\n")

# ------------------------------------------------------------
# 3. REPRODUCE ORIGINAL SCRIPT 22 ANALYTICAL CSV
# ------------------------------------------------------------

short_names <- c(
  "Walkable Access" = "Walkability",
  "Housing Affordability" = "Housing affordability",
  "Public Transportation" = "Public transportation",
  "Social & Cultural Access" = "Social & cultural access",
  "Family Services" = "Family services"
)

join_names <- function(x) {
  
  x <- unname(short_names[x])
  
  if (length(x) == 1) return(x)
  
  if (length(x) == 2) {
    return(paste(x, collapse = " and "))
  }
  
  paste0(
    paste(x[-length(x)], collapse = ", "),
    " and ",
    x[length(x)]
  )
}

profiles <- data.frame(
  final_rank = scores$final_rank,
  city = scores$city,
  mean_category_rank = scores$mean_category_rank,
  strength = character(5),
  weakness = character(5),
  stringsAsFactors = FALSE
)

for (i in seq_len(nrow(scores))) {
  
  ranks <- as.numeric(
    unlist(
      scores[i, categories, drop = FALSE],
      use.names = FALSE
    )
  )
  
  names(ranks) <- categories
  
  best_rank <- min(ranks)
  worst_rank <- max(ranks)
  
  profiles$strength[i] <- paste0(
    join_names(names(ranks)[ranks == best_rank]),
    " (#", best_rank, ")"
  )
  
  profiles$weakness[i] <- paste0(
    join_names(names(ranks)[ranks == worst_rank]),
    " (#", worst_rank, ")"
  )
}

# ------------------------------------------------------------
# 4. PRESENTATION CONTENT
# ------------------------------------------------------------

display <- profiles
display$y <- 5:1

display$strength_display <- c(
  "1st in walkability, transit,\nsocial access and family services",
  "1st in housing affordability",
  "2nd in walkability and\nhousing affordability",
  "2nd in public transportation",
  "3rd in social and cultural access"
)

display$weakness_display <- c(
  "3rd in housing affordability",
  "5th in public transportation",
  "5th in social and cultural access",
  "5th in walkability and\nhousing affordability",
  "5th in family services"
)

display$interpretation <- c(
  "Most consistently high-ranking\nacross the five categories.",
  "Strong affordability result,\nbut a pronounced transit trade-off.",
  "Competitive access and housing\nranks, with weaker social access.",
  "Strong relative transit position,\nbut lower access and housing ranks.",
  "No top-two category rankings;\nsocial access is its strongest result."
)

# ------------------------------------------------------------
# 5. APPROVED COLOR GRADIENT
# ------------------------------------------------------------

ink <- "#26343A"
muted <- "#61716F"
green <- "#345D52"
coral <- "#A45D50"
line_color <- "#D9E0DE"

rank_fills <- c(
  "1" = "#DCEFE5",
  "2" = "#E5EEE5",
  "3" = "#F0EEE8",
  "4" = "#F4E4DC",
  "5" = "#F4D8D4"
)

rank_inks <- c(
  "1" = "#285D4B",
  "2" = "#3B6859",
  "3" = "#62645B",
  "4" = "#956B5C",
  "5" = "#A45D50"
)

display$band <- unname(
  rank_fills[as.character(display$final_rank)]
)

stopifnot(!anyNA(display$band))

# ------------------------------------------------------------
# 6. MAIN CITY PROFILE GRAPHIC
# ------------------------------------------------------------

p_main <- ggplot() +
  
  geom_rect(
    data = display,
    aes(
      xmin = 0,
      xmax = 100,
      ymin = y - 0.43,
      ymax = y + 0.43
    ),
    fill = display$band,
    color = NA
  ) +
  
  annotate(
    "segment",
    x = c(15.5, 42.5, 68.5),
    xend = c(15.5, 42.5, 68.5),
    y = 0.57,
    yend = 5.43,
    color = line_color,
    linewidth = 0.45
  ) +
  
  annotate(
    "text",
    x = c(1.5, 17, 44, 70),
    y = 5.67,
    label = c(
      "OVERALL",
      "RELATIVE STRENGTH",
      "RELATIVE TRADE-OFF",
      "WHAT IT TELLS US"
    ),
    hjust = 0,
    size = 3.35,
    fontface = "bold",
    color = muted
  ) +
  
  geom_text(
    data = display,
    aes(
      x = 1.5,
      y = y + 0.10,
      label = paste0("#", final_rank),
      color = factor(final_rank)
    ),
    hjust = 0,
    size = 6,
    fontface = "bold"
  ) +
  
  scale_color_manual(
    values = rank_inks,
    guide = "none"
  ) +
  
  geom_text(
    data = display,
    aes(
      x = 6.3,
      y = y + 0.14,
      label = city
    ),
    hjust = 0,
    size = 4,
    fontface = "bold",
    color = ink
  ) +
  
  geom_text(
    data = display,
    aes(
      x = 6.3,
      y = y - 0.17,
      label = sprintf(
        "Mean: %.2f",
        mean_category_rank
      )
    ),
    hjust = 0,
    size = 3,
    color = muted
  ) +
  
  geom_text(
    data = display,
    aes(
      x = 17,
      y = y,
      label = strength_display
    ),
    hjust = 0,
    vjust = 0.5,
    lineheight = 1.3,
    size = 3.55,
    fontface = "bold",
    color = green
  ) +
  
  geom_text(
    data = display,
    aes(
      x = 44,
      y = y,
      label = weakness_display
    ),
    hjust = 0,
    vjust = 0.5,
    lineheight = 1.3,
    size = 3.55,
    color = coral
  ) +
  
  geom_text(
    data = display,
    aes(
      x = 70,
      y = y,
      label = interpretation
    ),
    hjust = 0,
    vjust = 0.5,
    lineheight = 1.3,
    size = 3.45,
    color = ink
  ) +
  
  scale_x_continuous(
    limits = c(0, 100),
    expand = c(0, 0)
  ) +
  
  scale_y_continuous(
    limits = c(0.5, 5.85),
    expand = c(0, 0)
  ) +
  
  coord_cartesian(clip = "off") +
  
  labs(
    title = "Five Randstad Cities, Five Different Profiles",
    subtitle = paste(
      "What each municipality does relatively well,",
      "where it lags, and how to interpret the results"
    )
  ) +
  
  theme_void(base_size = 13) +
  
  theme(
    plot.title = element_text(
      size = 21,
      face = "bold",
      color = ink,
      margin = margin(b = 9)
    ),
    plot.subtitle = element_text(
      size = 11.5,
      color = muted,
      margin = margin(b = 18)
    ),
    plot.margin = margin(
      22, 25, 0, 25
    )
  )

# ------------------------------------------------------------
# 7. GRID FOOTER
#
# Fixed physical layout:
#   - Two columns
#   - Independent text sections
#   - Dedicated source row
#   - No coordinate-based paragraph positioning
# ------------------------------------------------------------

footer_bg <- "#F5F6F8"
footer_heading <- "#345D52"
footer_text <- "#4F5F61"
footer_divider <- "#D2D9DC"

# Build one footer cell with its own rows.

footer_cell <- function(
    heading1,
    body1,
    heading2,
    body2
) {
  
  grid::grobTree(
    children = grid::gList(
      grid::textGrob(
        heading1,
        x = unit(0, "npc"),
        y = unit(0.91, "npc"),
        just = c("left", "top"),
        gp = gpar(
          fontsize = 10.2,
          fontface = "bold",
          col = footer_heading
        )
      ),
      
      grid::textGrob(
        body1,
        x = unit(0, "npc"),
        y = unit(0.78, "npc"),
        just = c("left", "top"),
        gp = gpar(
          fontsize = 9.1,
          col = footer_text,
          lineheight = 1.3
        )
      ),
      
      grid::textGrob(
        heading2,
        x = unit(0, "npc"),
        y = unit(0.42, "npc"),
        just = c("left", "top"),
        gp = gpar(
          fontsize = 10.2,
          fontface = "bold",
          col = footer_heading
        )
      ),
      
      grid::textGrob(
        body2,
        x = unit(0, "npc"),
        y = unit(0.29, "npc"),
        just = c("left", "top"),
        gp = gpar(
          fontsize = 9.1,
          col = footer_text,
          lineheight = 1.3
        )
      )
    )
  )
}

left_footer <- footer_cell(
  heading1 = "HOW TO READ",
  body1 = paste(
    "Each row shows a city's highest- and lowest-",
    "ranked category positions in this comparison.",
    "Lower mean rank indicates a higher overall place.",
    sep = "\n"
  ),
  heading2 = "PRACTICAL IMPLICATIONS",
  body2 = paste(
    "Even leading cities have trade-offs. Different",
    "priorities can change which city best fits a resident.",
    sep = "\n"
  )
)

right_footer <- footer_cell(
  heading1 = "METHODS & LIMITATIONS",
  body1 = paste(
    "Five categories, weighted equally at 20% each.",
    "Rankings are relative, not absolute measures",
    "of quality of life or individual circumstances.",
    sep = "\n"
  ),
  heading2 = "RANKING TIEBREAKER",
  body2 = paste(
    "Utrecht and Leiden both average 4.00. Utrecht",
    "ranks fourth via second-place category finishes.",
    sep = "\n"
  )
)

# Footer is assembled with explicit grid viewports.
# The source occupies a separate bottom strip.

draw_footer <- function() {
  
  grid.newpage()
  
  pushViewport(
    viewport(
      layout = grid.layout(
        nrow = 2,
        ncol = 1,
        heights = unit(
          c(2.35, 0.42),
          "inches"
        )
      )
    )
  )
  
  # Main shaded panel.
  
  pushViewport(
    viewport(
      layout.pos.row = 1,
      layout.pos.col = 1
    )
  )
  
  grid.rect(
    gp = gpar(
      fill = footer_bg,
      col = NA
    )
  )
  
  grid.lines(
    x = unit(c(0, 1), "npc"),
    y = unit(c(1, 1), "npc"),
    gp = gpar(
      col = footer_divider,
      lwd = 1
    )
  )
  
  # Left column.
  
  pushViewport(
    viewport(
      x = 0.055,
      y = 0.5,
      width = 0.41,
      height = 0.94,
      just = c("left", "center")
    )
  )
  
  grid.draw(left_footer)
  popViewport()
  
  # Right column.
  
  pushViewport(
    viewport(
      x = 0.535,
      y = 0.5,
      width = 0.41,
      height = 0.94,
      just = c("left", "center")
    )
  )
  
  grid.draw(right_footer)
  popViewport()
  
  # Central divider.
  
  grid.lines(
    x = unit(c(0.5, 0.5), "npc"),
    y = unit(c(0.12, 0.88), "npc"),
    gp = gpar(
      col = footer_divider,
      lwd = 1
    )
  )
  
  popViewport()
  
  # Source strip.
  
  pushViewport(
    viewport(
      layout.pos.row = 2,
      layout.pos.col = 1
    )
  )
  
  grid.rect(
    gp = gpar(
      fill = footer_bg,
      col = NA
    )
  )
  
  grid.lines(
    x = unit(c(0.035, 0.965), "npc"),
    y = unit(c(0.96, 0.96), "npc"),
    gp = gpar(
      col = footer_divider,
      lwd = 0.8
    )
  )
  
  grid.text(
    paste0(
      "SOURCE  |  Randstad Living Index, ",
      "Script 21 final category rankings. ",
      "Amsterdam is an unscored benchmark."
    ),
    x = unit(0.055, "npc"),
    y = unit(0.48, "npc"),
    just = c("left", "center"),
    gp = gpar(
      fontsize = 8.7,
      col = muted
    )
  )
  
  popViewport(2)
}

# ------------------------------------------------------------
# 8. DRAW COMPLETE FIGURE
#
# Use one device with separate grid regions:
#   Top = main city-profile graphic
#   Bottom = fixed-height footer
# ------------------------------------------------------------

draw_complete_figure <- function() {
  
  grid.newpage()
  
  pushViewport(
    viewport(
      layout = grid.layout(
        nrow = 2,
        ncol = 1,
        heights = unit(
          c(7.4, 2.77),
          "inches"
        )
      )
    )
  )
  
  # Main graphic.
  
  pushViewport(
    viewport(
      layout.pos.row = 1,
      layout.pos.col = 1
    )
  )
  
  print(
    p_main,
    newpage = FALSE
  )
  
  popViewport()
  
  # Footer region.
  
  pushViewport(
    viewport(
      layout.pos.row = 2,
      layout.pos.col = 1
    )
  )
  
  # Draw footer without opening a new page.
  
  grid.rect(
    gp = gpar(
      fill = footer_bg,
      col = NA
    )
  )
  
  grid.lines(
    x = unit(c(0, 1), "npc"),
    y = unit(c(1, 1), "npc"),
    gp = gpar(
      col = footer_divider,
      lwd = 1
    )
  )
  
  # Divider.
  
  grid.lines(
    x = unit(c(0.5, 0.5), "npc"),
    y = unit(c(0.18, 0.91), "npc"),
    gp = gpar(
      col = footer_divider,
      lwd = 1
    )
  )
  
  # Left footer content.
  
  pushViewport(
    viewport(
      x = 0.055,
      y = 0.58,
      width = 0.41,
      height = 0.78,
      just = c("left", "center")
    )
  )
  
  grid.draw(left_footer)
  popViewport()
  
  # Right footer content.
  
  pushViewport(
    viewport(
      x = 0.535,
      y = 0.58,
      width = 0.41,
      height = 0.78,
      just = c("left", "center")
    )
  )
  
  grid.draw(right_footer)
  popViewport()
  
  # Source separator.
  
  grid.lines(
    x = unit(c(0.035, 0.965), "npc"),
    y = unit(c(0.17, 0.17), "npc"),
    gp = gpar(
      col = footer_divider,
      lwd = 0.8
    )
  )
  
  # Source.
  
  grid.text(
    paste0(
      "SOURCE  |  Randstad Living Index, ",
      "Script 21 final category rankings. ",
      "Amsterdam is an unscored benchmark."
    ),
    x = unit(0.055, "npc"),
    y = unit(0.075, "npc"),
    just = c("left", "center"),
    gp = gpar(
      fontsize = 8.7,
      col = muted
    )
  )
  
  popViewport(2)
}

# ------------------------------------------------------------
# 9. VALIDATE ORIGINAL ANALYTICAL CSV
# ------------------------------------------------------------

original_csv <- file.path(
  "outputs",
  "final_scoreboard",
  "22_city_strengths_tradeoffs.csv"
)

preview_csv <- file.path(
  out_dir,
  "22_city_strengths_tradeoffs.csv"
)

if (file.exists(original_csv)) {
  
  original <- read.csv(
    original_csv,
    check.names = FALSE
  )
  
  comparison <- all.equal(
    original,
    profiles,
    check.attributes = FALSE
  )
  
  if (!isTRUE(comparison)) {
    print(comparison)
    stop("Analytical CSV differs from original Script 22.")
  }
  
  cat("\nAnalytical CSV comparison: IDENTICAL\n")
}

write.csv(
  profiles,
  preview_csv,
  row.names = FALSE
)

# ------------------------------------------------------------
# 10. EXPORT PNG AND PDF
# ------------------------------------------------------------

png_path <- file.path(
  out_dir,
  "22_city_profiles_preview.png"
)

pdf_path <- file.path(
  out_dir,
  "22_city_profiles_preview.pdf"
)

# The full graphic is rendered at a fixed physical size.

grDevices::png(
  filename = png_path,
  width = 18,
  height = 10.17,
  units = "in",
  res = 300,
  bg = "white",
  type = "cairo"
)

draw_complete_figure()

grDevices::dev.off()

grDevices::pdf(
  file = pdf_path,
  width = 18,
  height = 10.17,
  bg = "white",
  useDingbats = FALSE
)

draw_complete_figure()

grDevices::dev.off()

# ------------------------------------------------------------
# 11. FINAL CHECKS
# ------------------------------------------------------------

stopifnot(
  file.exists(png_path),
  file.exists(pdf_path),
  file.exists(preview_csv)
)

cat("\n========================================\n")
cat("FIGURE 22 PREVIEW COMPLETE\n")
cat("========================================\n")

cat("\nGenerated files:\n")
cat(png_path, "\n")
cat(pdf_path, "\n")
cat(preview_csv, "\n")

cat("\nOriginal final_scoreboard files preserved.\n")

cat("\n=== END FIGURE 22 PREVIEW ===\n")
