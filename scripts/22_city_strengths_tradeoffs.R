
# ============================================================
# RANDSTAD LIVING INDEX
# SCRIPT 22 — FIVE RANDSTAD CITY PROFILES
# December 2026
#
# Reads verified results from Script 21.
#
# Outputs:
#   22_city_strengths_tradeoffs.csv
#   22_city_strengths_tradeoffs.png
#   22_city_strengths_tradeoffs.pdf
#
# Three independent panels prevent text overlap.
# ============================================================

library(ggplot2)
library(patchwork)

options(scipen = 999)

# ------------------------------------------------------------
# 1. PROJECT SETTINGS
# ------------------------------------------------------------

out_dir <- "outputs/final_scoreboard"

input_file <- file.path(
  out_dir,
  "21_final_city_scoreboard.csv"
)

if (!file.exists(input_file)) {
  stop(
    "Script 21 scoreboard not found: ",
    input_file,
    "\nRun Script 21 first."
  )
}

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

required <- c(
  "city",
  "final_rank",
  "mean_category_rank",
  categories
)

if (!all(required %in% names(scores))) {
  stop(
    "Missing scoreboard columns: ",
    paste(
      setdiff(required, names(scores)),
      collapse = ", "
    )
  )
}

scores <- scores[
  order(scores$final_rank),
]

rownames(scores) <- NULL

# ------------------------------------------------------------
# 2. VALIDATE SCRIPT 21 RESULTS
# ------------------------------------------------------------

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

for (category_name in categories) {
  
  stopifnot(
    identical(
      sort(as.integer(scores[[category_name]])),
      1:5
    )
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

# ------------------------------------------------------------
# 3. CALCULATE STRENGTHS AND WEAKNESSES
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
  
  if (length(x) == 1) {
    return(x)
  }
  
  if (length(x) == 2) {
    return(paste(x, collapse = " and "))
  }
  
  paste0(
    paste(
      x[-length(x)],
      collapse = ", "
    ),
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
  y = 5:1,
  stringsAsFactors = FALSE
)

for (i in seq_len(nrow(scores))) {
  
  ranks <- as.numeric(
    scores[i, categories]
  )
  
  names(ranks) <- categories
  
  best_rank <- min(ranks)
  worst_rank <- max(ranks)
  
  profiles$strength[i] <- paste0(
    join_names(
      names(ranks)[ranks == best_rank]
    ),
    " (#",
    best_rank,
    ")"
  )
  
  profiles$weakness[i] <- paste0(
    join_names(
      names(ranks)[ranks == worst_rank]
    ),
    " (#",
    worst_rank,
    ")"
  )
}

# Export full, unabridged descriptions.

write.csv(
  profiles[
    ,
    c(
      "final_rank",
      "city",
      "mean_category_rank",
      "strength",
      "weakness"
    )
  ],
  file.path(
    out_dir,
    "22_city_strengths_tradeoffs.csv"
  ),
  row.names = FALSE
)

# ------------------------------------------------------------
# 4. VISUAL PRESENTATION LABELS
# ------------------------------------------------------------

# These are shortened only for presentation.
# The original calculated results remain unchanged.

visual <- profiles

visual$strength_line1 <- c(
  "Walkability, public transport,",
  "Housing affordability (#1)",
  "Walkability and housing affordability (#2)",
  "Public transportation (#2)",
  "Social & cultural access (#3)"
)

visual$strength_line2 <- c(
  "social & cultural access, family services (#1)",
  "",
  "",
  "",
  ""
)

visual$weakness_display <- c(
  "Housing affordability (#3)",
  "Public transportation (#5)",
  "Social & cultural access (#5)",
  "Walkability and housing affordability (#5)",
  "Family services (#5)"
)

# Confirm labels agree with Script 21 rankings.

expected_ranks <- matrix(
  c(
    1, 3, 1, 1, 1,
    3, 1, 5, 2, 2,
    2, 2, 3, 5, 3,
    5, 5, 2, 4, 4,
    4, 4, 4, 3, 5
  ),
  nrow = 5,
  byrow = TRUE
)

actual_ranks <- as.matrix(
  scores[categories]
)

stopifnot(
  all(actual_ranks == expected_ranks)
)

# ------------------------------------------------------------
# 5. COLORS AND BACKGROUNDS
# ------------------------------------------------------------

rank_colors <- c(
  "1" = "#BFE4D4",
  "2" = "#CBE0D2",
  "3" = "#DAD8CE",
  "4" = "#E6D0C8",
  "5" = "#F2C7BF"
)

backgrounds <- data.frame(
  ymin = visual$y - 0.42,
  ymax = visual$y + 0.42,
  fill = rep(
    c("#F2F6F4", "#FAFBFA"),
    length.out = 5
  )
)

add_background <- function() {
  
  geom_rect(
    data = backgrounds,
    aes(
      xmin = -Inf,
      xmax = Inf,
      ymin = ymin,
      ymax = ymax
    ),
    fill = backgrounds$fill,
    inherit.aes = FALSE
  )
}

# Reserve a separate header band above the rows.

shared_y <- scale_y_continuous(
  limits = c(0.48, 6.05),
  expand = c(0, 0)
)

shared_theme <- theme_void(
  base_size = 12
) +
  theme(
    plot.margin = margin(0, 0, 0, 0),
    legend.position = "none"
  )

# ------------------------------------------------------------
# 6. PANEL A — OVERALL RANK
# ------------------------------------------------------------

p_city <- ggplot() +
  
  add_background() +
  
  geom_text(
    data = visual,
    aes(
      x = 0.06,
      y = y,
      label = paste0(
        "#",
        final_rank
      )
    ),
    hjust = 0,
    size = 5.0,
    fontface = "bold",
    color = "#345D52"
  ) +
  
  geom_text(
    data = visual,
    aes(
      x = 0.35,
      y = y + 0.13,
      label = city
    ),
    hjust = 0,
    size = 4.1,
    fontface = "bold",
    color = "#26343A"
  ) +
  
  geom_text(
    data = visual,
    aes(
      x = 0.35,
      y = y - 0.17,
      label = sprintf(
        "Mean rank: %.2f",
        mean_category_rank
      )
    ),
    hjust = 0,
    size = 2.7,
    color = "#62716F"
  ) +
  
  annotate(
    "text",
    x = 0.06,
    y = 5.97,
    label = "OVERALL",
    hjust = 0,
    size = 3.1,
    fontface = "bold",
    color = "#62716F"
  ) +
  
  scale_x_continuous(
    limits = c(0, 1.55),
    expand = c(0, 0)
  ) +
  
  shared_y +
  shared_theme

# ------------------------------------------------------------
# 7. PANEL B — STRENGTHS AND TRADE-OFFS
# ------------------------------------------------------------

normal <- visual[
  visual$city != "Den Haag",
]

denhaag <- visual[
  visual$city == "Den Haag",
]

p_text <- ggplot() +
  
  add_background() +
  
  # Four standard city profiles.
  
  geom_text(
    data = normal,
    aes(
      x = 0.03,
      y = y + 0.13,
      label = paste0(
        "STRENGTH  ",
        strength_line1
      )
    ),
    hjust = 0,
    size = 2.85,
    fontface = "bold",
    color = "#345D52"
  ) +
  
  geom_text(
    data = normal,
    aes(
      x = 0.03,
      y = y - 0.17,
      label = paste0(
        "TRADE-OFF  ",
        weakness_display
      )
    ),
    hjust = 0,
    size = 2.8,
    color = "#A45D50"
  ) +
  
  # Den Haag: dedicated two-line strength.
  
  geom_text(
    data = denhaag,
    aes(
      x = 0.03,
      y = y + 0.23,
      label = paste0(
        "STRENGTH  ",
        strength_line1
      )
    ),
    hjust = 0,
    size = 2.8,
    fontface = "bold",
    color = "#345D52"
  ) +
  
  geom_text(
    data = denhaag,
    aes(
      x = 0.03,
      y = y + 0.02,
      label = strength_line2
    ),
    hjust = 0,
    size = 2.8,
    fontface = "bold",
    color = "#345D52"
  ) +
  
  geom_text(
    data = denhaag,
    aes(
      x = 0.03,
      y = y - 0.25,
      label = paste0(
        "TRADE-OFF  ",
        weakness_display
      )
    ),
    hjust = 0,
    size = 2.75,
    color = "#A45D50"
  ) +
  
  annotate(
    "text",
    x = 0.03,
    y = 5.97,
    label = "RELATIVE STRENGTHS & TRADE-OFFS",
    hjust = 0,
    size = 3.1,
    fontface = "bold",
    color = "#62716F"
  ) +
  
  scale_x_continuous(
    limits = c(0, 1),
    expand = c(0, 0)
  ) +
  
  shared_y +
  shared_theme

# ------------------------------------------------------------
# 8. PANEL C — CATEGORY RANKS
# ------------------------------------------------------------

dots <- do.call(
  rbind,
  lapply(
    seq_len(nrow(scores)),
    function(i) {
      
      data.frame(
        y = visual$y[i],
        x = 1:5,
        category_rank = as.integer(
          unlist(
            scores[i, categories]
          )
        )
      )
    }
  )
)

dots$category_rank <- factor(
  dots$category_rank,
  levels = 1:5
)

p_dots <- ggplot() +
  
  add_background() +
  
  geom_point(
    data = dots,
    aes(
      x = x,
      y = y,
      fill = category_rank
    ),
    shape = 21,
    size = 9.5,
    stroke = 0.4,
    color = "white"
  ) +
  
  geom_text(
    data = dots,
    aes(
      x = x,
      y = y,
      label = category_rank
    ),
    size = 3.8,
    fontface = "bold",
    color = "#26343A"
  ) +
  
  annotate(
    "text",
    x = 3,
    y = 5.97,
    label = "CATEGORY RANKS",
    size = 3.1,
    fontface = "bold",
    color = "#62716F"
  ) +
  
  # Descriptive category headings.
  # Two lines prevent neighboring labels colliding.
  
  annotate(
    "text",
    x = 1:5,
    y = 5.59,
    label = c(
      "Walkability",
      "Affordability",
      "Public\nTransit",
      "Social &\nCulture",
      "Family\nServices"
    ),
    size = 2.65,
    lineheight = 0.95,
    color = "#62716F"
  ) +
  
  scale_fill_manual(
    values = rank_colors
  ) +
  
  scale_x_continuous(
    limits = c(0.5, 5.5),
    expand = c(0, 0)
  ) +
  
  shared_y +
  shared_theme

# ------------------------------------------------------------
# 9. COMBINE THREE PANELS
# ------------------------------------------------------------

# The third panel is wider than before.
# The full output is also 19 inches wide.

final_plot <- (
  p_city +
    p_text +
    p_dots +
    plot_layout(
      widths = c(
        2.7,
        6.5,
        6.2
      )
    )
) +
  
  plot_annotation(
    
    title = paste(
      "Five Randstad Cities,",
      "Five Different Profiles"
    ),
    
    subtitle = paste(
      "Relative strengths and trade-offs",
      "across five equally weighted categories"
    ),
    
    caption = paste0(
      "Source: Randstad Living Index, Script 21.",
      " Five categories weighted equally (20% each).\n",
      "1 (green) = strongest; 5 (coral) = weakest.",
      " Rankings are relative, not absolute quality scores.\n",
      "Amsterdam is an unscored benchmark.",
      " Utrecht ranks above Leiden on the documented tiebreaker."
    ),
    
    theme = theme(
      
      plot.title = element_text(
        face = "bold",
        size = 21,
        color = "#26343A",
        margin = margin(b = 8)
      ),
      
      plot.subtitle = element_text(
        size = 11,
        color = "#62716F",
        margin = margin(b = 12)
      ),
      
      plot.caption = element_text(
        size = 9,
        color = "#64736F",
        hjust = 0,
        lineheight = 1.3,
        margin = margin(t = 12)
      ),
      
      plot.margin = margin(
        20,
        20,
        18,
        20
      )
    )
  )

# ------------------------------------------------------------
# 10. EXPORT FINAL FILES
# ------------------------------------------------------------

ggsave(
  filename = file.path(
    out_dir,
    "22_city_strengths_tradeoffs.png"
  ),
  plot = final_plot,
  width = 19,
  height = 8.5,
  dpi = 300,
  bg = "white"
)

ggsave(
  filename = file.path(
    out_dir,
    "22_city_strengths_tradeoffs.pdf"
  ),
  plot = final_plot,
  width = 19,
  height = 8.5,
  bg = "white"
)

# ------------------------------------------------------------
# 11. FINAL CONFIRMATION
# ------------------------------------------------------------

cat("\n========================================\n")
cat("SCRIPT 22 COMPLETE\n")
cat("========================================\n")

cat("\nOutput directory:\n")
cat(normalizePath(out_dir), "\n")

cat("\nFiles created:\n")
cat("22_city_strengths_tradeoffs.csv\n")
cat("22_city_strengths_tradeoffs.png\n")
cat("22_city_strengths_tradeoffs.pdf\n")

cat("\nAll category ranks verified against Script 21.\n")

print(final_plot)
