# ============================================================
# RANDSTAD LIVING INDEX
# 01 - SHARED DATA, CHARTS AND MAP FUNCTIONS
#
# All visualization scripts:
# 1. Save their current PNG to its fixed filename
# 2. Display the plot once in RStudio's Plots tab
#
# This script itself generates NO plots.
# ============================================================

library(sf)
library(ggplot2)

# 1. MUNICIPALITIES AND CBS FIELDS ----------------------------

rli_cities <- c(
  GM0503 = "Delft",
  GM0518 = "Den Haag",
  GM0546 = "Leiden",
  GM0599 = "Rotterdam",
  GM0344 = "Utrecht",
  GM0363 = "Amsterdam"
)

rli_missing <- c(
  -99997, -99995, -99991,
  99997,  99995,  99991
)

rli_fields <- c(
  Supermarkets = "grote_supermarkt_gemiddelde_afstand_in_km",
  Daily_shops = "winkels_ov_dagelijkse_levensm_gem_afst_in_km",
  GP = "huisartsenpraktijk_gemiddelde_afstand_in_km",
  Pharmacies = "apotheek_gemiddelde_afstand_in_km",
  Cafes = "cafe_gemiddelde_afstand_in_km",
  Restaurants = "restaurant_gemiddelde_afstand_in_km",
  Libraries = "bibliotheek_gemiddelde_afstand_in_km",
  Museums = "gemiddelde_afstand_tot_museum",
  Cinemas = "bioscoop_gemiddelde_afstand_in_km",
  Theater = "theater_gemiddelde_afstand_in_km",
  Childcare = "kinderdagverblijf_gemiddelde_afstand_in_km",
  Primary = "basisonderwijs_gemiddelde_afstand_in_km",
  Secondary = "voortgezet_onderwijs_gem_afstand_in_km",
  Rail = "treinstation_gemiddelde_afstand_in_km",
  Interchange = "overstapstation_gemiddelde_afstand_in_km"
)

# 2. LOAD VERIFIED GEOGRAPHY ---------------------------------

rli_load <- function() {
  
  b <- sf::st_read(
    "data/processed/randstad_buurten_2024.gpkg",
    quiet = TRUE
  )
  
  g <- sf::st_read(
    "data/processed/randstad_gemeenten_2024.gpkg",
    quiet = TRUE
  )
  
  stopifnot(
    nrow(b) == 978,
    nrow(g) == 6,
    setequal(b$gemeentecode, names(rli_cities)),
    setequal(g$gemeentecode, names(rli_cities)),
    !anyDuplicated(b$buurtcode),
    !anyDuplicated(g$gemeentecode),
    all(unname(rli_fields) %in% names(b)),
    all(unname(rli_fields) %in% names(g))
  )
  
  list(buurten = b, gemeenten = g)
}

# 3. EXCLUDE INVALID OBSERVATIONS -----------------------------

rli_valid <- function(population, distance) {
  
  is.finite(population) &
    population > 0 &
    !(population %in% rli_missing) &
    is.finite(distance) &
    distance >= 0 &
    !(distance %in% rli_missing)
}

rli_distances <- function(b, field) {
  
  stopifnot(field %in% names(b))
  
  p <- as.numeric(b$aantal_inwoners)
  d <- as.numeric(b[[field]])
  
  d[!rli_valid(p, d)] <- NA_real_
  
  d
}

# 4. CALCULATE MUNICIPALITY SUMMARIES -------------------------

rli_summary <- function(b, g, indicators) {
  
  stopifnot(
    all(unname(indicators) %in% names(b)),
    all(unname(indicators) %in% names(g))
  )
  
  out <- do.call(rbind, lapply(
    names(indicators), function(indicator_name) {
      
      field <- unname(indicators[indicator_name])
      
      do.call(rbind, lapply(
        names(rli_cities), function(code) {
          
          rows <- b$gemeentecode == code
          city_row <- match(code, g$gemeentecode)
          
          p <- as.numeric(
            b$aantal_inwoners[rows]
          )
          
          d <- as.numeric(
            b[[field]][rows]
          )
          
          valid <- rli_valid(p, d)
          
          official_pop <- as.numeric(
            g$aantal_inwoners[city_row]
          )
          
          official_km <- as.numeric(
            g[[field]][city_row]
          )
          
          stopifnot(
            any(valid),
            length(official_pop) == 1,
            is.finite(official_pop),
            official_pop > 0,
            length(official_km) == 1,
            is.finite(official_km),
            official_km >= 0,
            !(official_km %in% rli_missing)
          )
          
          estimate <- weighted.mean(
            d[valid],
            w = p[valid]
          )
          
          data.frame(
            gemeentecode = code,
            city = unname(rli_cities[code]),
            indicator = indicator_name,
            official_km = official_km,
            estimated_km = estimate,
            difference_km = estimate - official_km,
            coverage_pct = 100 *
              sum(p[valid]) / official_pop,
            valid_buurten = sum(valid),
            benchmark = code == "GM0363"
          )
        }
      ))
    }
  ))
  
  stopifnot(
    all(out$coverage_pct[!out$benchmark] >= 90)
  )
  
  out
}

# 5. SAVE AND DISPLAY EACH FINISHED PLOT ----------------------

# IMPORTANT:
# This is the corrected function.
#
# ggsave() writes the approved image to disk.
# print(plot) adds ONE entry to RStudio's Plots tab.
#
# Scripts 01 and 02 do not call this function.
# Scripts 03-08 call it for their approved figures.

rli_save_plot <- function(plot, filename, width, height) {
  
  dir.create(
    dirname(filename),
    recursive = TRUE,
    showWarnings = FALSE
  )
  
  # Save the full-resolution PNG.
  ggplot2::ggsave(
    filename = filename,
    plot = plot,
    width = width,
    height = height,
    dpi = 300,
    bg = "white"
  )
  
  stopifnot(file.exists(filename))
  
  # Display this plot exactly once in the active
  # RStudio graphics device.
  print(plot)
  
  cat("Saved and displayed:", filename, "\n")
  
  invisible(filename)
}

# 6. SHARED CHART TYPOGRAPHY ----------------------------------

rli_chart_theme <- function() {
  
  ggplot2::theme_minimal(base_size = 10) +
    
    ggplot2::theme(
      plot.title = element_text(
        face = "bold",
        size = 15
      ),
      
      plot.subtitle = element_text(
        size = 9.5,
        color = "grey40",
        margin = margin(b = 10)
      ),
      
      strip.text = element_text(
        face = "bold",
        size = 10,
        margin = margin(t = 5, b = 6)
      ),
      
      axis.text = element_text(size = 9),
      
      axis.title = element_text(size = 9),
      
      panel.grid.major.y = element_blank(),
      
      panel.grid.minor = element_blank(),
      
      panel.spacing = grid::unit(0.7, "cm"),
      
      legend.position = "bottom",
      
      legend.title = element_blank(),
      
      legend.text = element_text(size = 9),
      
      plot.caption = element_text(
        size = 8,
        color = "grey45",
        hjust = 0,
        lineheight = 1.15
      ),
      
      plot.margin = margin(12, 15, 12, 12)
    )
}

# 7. SHARED CITY COMPARISON CHART -----------------------------

rli_make_chart <- function(
    data, title, subtitle, caption,
    filename, x_title,
    ncol = 3, width = 15, height = 8,
    city_order = unname(rli_cities)
) {
  
  stopifnot(
    all(c(
      "city", "metric", "value",
      "label", "benchmark"
    ) %in% names(data)),
    all(is.finite(data$value)),
    all(data$value >= 0),
    setequal(data$city, city_order)
  )
  
  data$city_plot <- factor(
    as.character(data$city),
    levels = rev(city_order)
  )
  
  data$metric <- factor(
    as.character(data$metric),
    levels = unique(as.character(data$metric))
  )
  
  data$group <- ifelse(
    data$benchmark,
    "Amsterdam benchmark",
    "Five scored cities"
  )
  
  chart <- ggplot(
    data,
    aes(x = value, y = city_plot)
  ) +
    
    geom_segment(
      aes(
        x = 0,
        xend = value,
        yend = city_plot
      ),
      color = "#D1D5DB",
      linewidth = 0.7
    ) +
    
    geom_point(
      aes(color = group),
      size = 2.7
    ) +
    
    geom_text(
      aes(label = label),
      hjust = -0.8,
      size = 2.8
    ) +
    
    facet_wrap(
      ~metric,
      ncol = ncol,
      scales = "free_x"
    ) +
    
    scale_color_manual(
      values = c(
        "Five scored cities" = "#397C9E",
        "Amsterdam benchmark" = "#999999"
      )
    ) +
    
    scale_x_continuous(
      expand = expansion(
        mult = c(0.01, 0.34)
      )
    ) +
    
    labs(
      title = title,
      subtitle = subtitle,
      x = x_title,
      y = NULL,
      color = NULL,
      caption = caption
    ) +
    
    rli_chart_theme()
  
  rli_save_plot(
    chart,
    filename,
    width,
    height
  )
  
  invisible(chart)
}

# 8. STANDARD CATEGORY ANALYSIS -------------------------------

rli_category <- function(
    geo, indicators, csv_file, png_file,
    title, subtitle, caption, x_title,
    ncol, width, height
) {
  
  results <- rli_summary(
    geo$buurten,
    geo$gemeenten,
    indicators
  )
  
  dir.create(
    "outputs",
    showWarnings = FALSE
  )
  
  write.csv(
    results,
    csv_file,
    row.names = FALSE
  )
  
  chart_data <- data.frame(
    city = results$city,
    metric = results$indicator,
    value = results$estimated_km,
    benchmark = results$benchmark,
    
    label = sprintf(
      "%.2f",
      floor(
        results$estimated_km * 100 + 0.5
      ) / 100
    )
  )
  
  rli_make_chart(
    data = chart_data,
    title = title,
    subtitle = subtitle,
    caption = caption,
    filename = png_file,
    x_title = x_title,
    ncol = ncol,
    width = width,
    height = height
  )
  
  invisible(results)
}

# 9. SIX-CITY SMALL-MULTIPLE MAP FUNCTION ---------------------

rli_make_map <- function(
    b, g, values,
    breaks, labels, colors,
    title, subtitle, caption,
    filename, legend_title
) {
  
  if (!requireNamespace("patchwork", quietly = TRUE)) {
    stop("Install patchwork with install.packages('patchwork')")
  }
  
  stopifnot(
    length(values) == nrow(b),
    length(labels) == length(colors),
    length(breaks) == length(labels) + 1,
    all(diff(breaks) > 0)
  )
  
  map_b <- sf::st_transform(b, 28992)
  map_g <- sf::st_transform(g, 28992)
  
  bands <- cut(
    as.numeric(values),
    breaks = breaks,
    labels = labels,
    right = TRUE,
    include.lowest = TRUE
  )
  
  band_text <- as.character(bands)
  band_text[is.na(band_text)] <- "No data"
  
  map_b$map_band <- factor(
    band_text,
    levels = c(labels, "No data")
  )
  
  palette <- c(
    setNames(colors, labels),
    "No data" = "#D1D5DB"
  )
  
  # Each city has its own independently zoomed map.
  # City names appear above their polygons.
  # All panels share the same indicator thresholds.
  
  make_panel <- function(code) {
    
    b_city <- map_b[
      map_b$gemeentecode == code,
    ]
    
    g_city <- map_g[
      map_g$gemeentecode == code,
    ]
    
    stopifnot(
      nrow(b_city) > 0,
      nrow(g_city) == 1
    )
    
    bbox <- sf::st_bbox(g_city)
    
    xmin <- unname(bbox["xmin"])
    xmax <- unname(bbox["xmax"])
    ymin <- unname(bbox["ymin"])
    ymax <- unname(bbox["ymax"])
    
    cx <- (xmin + xmax) / 2
    cy <- (ymin + ymax) / 2
    
    ratio <- 1.25
    
    view_width <- max(
      (xmax - xmin) * 1.10,
      (ymax - ymin) * 1.10 * ratio
    )
    
    view_height <- view_width / ratio
    
    xlim <- cx +
      c(-view_width / 2, view_width / 2)
    
    ylim <- cy +
      c(-view_height / 2, view_height / 2)
    
    ggplot() +
      
      geom_sf(
        data = b_city,
        aes(fill = map_band),
        color = "white",
        linewidth = 0.08
      ) +
      
      geom_sf(
        data = g_city,
        fill = NA,
        color = "#303D47",
        linewidth = 0.55
      ) +
      
      scale_fill_manual(
        values = palette,
        limits = names(palette),
        drop = FALSE,
        guide = "none"
      ) +
      
      coord_sf(
        xlim = xlim,
        ylim = ylim,
        default_crs = sf::st_crs(28992),
        datum = NA,
        expand = FALSE
      ) +
      
      labs(
        title = unname(rli_cities[code])
      ) +
      
      theme_void(base_size = 10) +
      
      theme(
        plot.title = element_text(
          face = "bold",
          size = 10.5,
          color = "#765358",
          hjust = 0.5,
          margin = margin(b = 5)
        ),
        
        panel.border = element_rect(
          fill = NA,
          color = "#b48b8f",
          linewidth = 0.35
        ),
        
        panel.background = element_rect(
          fill = "#FDFBFB",
          color = NA
        ),
        
        legend.position = "none",
        
        plot.margin = margin(
          5, 5, 5, 5
        )
      )
  }
  
  # 10. SIX PANELS AND ONE SHARED LEGEND ----------------------
  
  panels <- lapply(
    names(rli_cities),
    make_panel
  )
  
  map_grid <- patchwork::wrap_plots(
    panels,
    ncol = 3,
    nrow = 2
  )
  
  legend_names <- names(palette)
  i <- seq_along(legend_names)
  
  legend_data <- data.frame(
    category = factor(
      legend_names,
      levels = legend_names
    ),
    column = (i - 1) %% 4,
    row = 1 - floor((i - 1) / 4)
  )
  
  legend_data$swatch_x <-
    legend_data$column * 3 + 0.35
  
  legend_data$text_x <-
    legend_data$column * 3 + 0.68
  
  legend_plot <- ggplot(legend_data) +
    
    geom_tile(
      aes(
        x = swatch_x,
        y = row,
        fill = category
      ),
      width = 0.32,
      height = 0.35
    ) +
    
    geom_text(
      aes(
        x = text_x,
        y = row,
        label = category
      ),
      hjust = 0,
      size = 2.8
    ) +
    
    scale_fill_manual(
      values = palette,
      guide = "none"
    ) +
    
    coord_cartesian(
      xlim = c(0, 12),
      ylim = c(-0.4, 1.5),
      clip = "off"
    ) +
    
    labs(
      title = legend_title
    ) +
    
    theme_void(base_size = 10) +
    
    theme(
      plot.title = element_text(
        face = "bold",
        size = 10,
        margin = margin(b = 3)
      ),
      
      plot.margin = margin(
        0, 10, 0, 10
      )
    )
  
  final_map <- (
    map_grid / legend_plot
  ) +
    
    patchwork::plot_layout(
      heights = c(9, 1.2)
    ) +
    
    patchwork::plot_annotation(
      title = title,
      subtitle = subtitle,
      caption = paste0(
        caption,
        "\nCities are independently zoomed; ",
        "map scales differ between panels."
      ),
      
      theme = theme(
        plot.title = element_text(
          face = "bold",
          size = 15
        ),
        
        plot.subtitle = element_text(
          size = 9.5,
          color = "grey40",
          margin = margin(b = 10)
        ),
        
        plot.caption = element_text(
          size = 8,
          color = "grey45",
          hjust = 0
        ),
        
        plot.margin = margin(
          12, 16, 12, 12
        )
      )
    )
  
  # Save AND register one map in RStudio's Plots tab.
  rli_save_plot(
    final_map,
    filename,
    width = 16,
    height = 10.8
  )
  
  invisible(final_map)
}

# 11. RUN THE CBS DATA AUDIT ----------------------------------

geo <- rli_load()

dir.create(
  "outputs",
  showWarnings = FALSE
)

write.csv(
  data.frame(
    field = names(
      sf::st_drop_geometry(geo$buurten)
    )
  ),
  "outputs/cbs_2024_all_fields.csv",
  row.names = FALSE
)

audit <- rli_summary(
  geo$buurten,
  geo$gemeenten,
  rli_fields
)

write.csv(
  audit,
  "outputs/cbs_2024_coverage_by_city.csv",
  row.names = FALSE
)

cat(
  "\nCBS audit passed:",
  nrow(geo$buurten),
  "neighborhoods,",
  nrow(geo$gemeenten),
  "municipalities.\n"
)

cat(
  "Minimum scored-city coverage:",
  round(
    min(audit$coverage_pct[!audit$benchmark]),
    3
  ),
  "%\n"
)