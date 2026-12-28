# Randstad Living Index — first R data inspection
# Double-click randstad-living-index.Rproj first, so project-relative paths work.
# Do not edit the raw downloaded data.

if (!requireNamespace("sf", quietly = TRUE)) {
  stop("Install the sf package first: install.packages('sf')")
}

files <- list.files("data/raw/cbs/wijkbuurtkaart_2024_v3",
                    pattern = "\\.gpkg$", full.names = TRUE,
                    recursive = TRUE, ignore.case = TRUE)
if (length(files) != 1) {
  stop("Expected exactly one .gpkg under data/raw/cbs/wijkbuurtkaart_2024_v3/; found ",
       length(files), ". Check extraction and location.")
}
gpkg <- files[[1]]
cat("GeoPackage:", gpkg, "\n")
layers <- sf::st_layers(gpkg)
print(layers)

hits <- grep("buurt", layers$name, value = TRUE, ignore.case = TRUE)
if (length(hits) != 1) stop("Please inspect the printed layer names and update `hits` to select the buurt layer.")

buurten <- sf::st_read(gpkg, layer = hits, quiet = TRUE)
cat("Buurt rows:", nrow(buurten), "\n")
cat("CRS:", sf::st_crs(buurten)$input, "\n")
fields <- names(buurten)
cat("\nAvailable fields (all):\n")
print(fields)

keywords <- "gemeente|buurt|inwon|supermarkt|huisarts|apoth|levensmidd|caf|restaurant|biblioth|museum|school|opvang|station"
matching <- fields[grepl(keywords, fields, ignore.case = TRUE)]
cat("\nPotentially useful fields:\n")
print(matching)

# Preserve field names and types for the next session, without pretending all are usable.
dir.create("outputs", recursive = TRUE, showWarnings = FALSE)
write.csv(data.frame(field = fields,
                     field_class = vapply(sf::st_drop_geometry(buurten),
                                           function(x) paste(class(x), collapse = ";"), character(1))),
          "outputs/cbs_2024_field_inventory.csv", row.names = FALSE)
cat("\nSaved outputs/cbs_2024_field_inventory.csv\n")
cat("Next step: identify code, population and amenity fields, then audit missingness for our five cities.\n")
