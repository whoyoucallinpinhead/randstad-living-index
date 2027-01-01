
# Randstad Living Index

### A preference-based GIS and R comparison of urban living conditions in the Netherlands

**Status: Five-category index completed | GIS maps, R figures, methodology, and underlying results available**

## About the project

What makes one city a better place to live than another?

The answer depends on both measurable urban conditions and the priorities of the person making the decision.

The **Randstad Living Index** is an independent GIS and R project comparing five Dutch municipalities through a transparent, preference-based ranking system.

The central research question is:

> Which of five selected Randstad municipalities performs best across walkable access, housing affordability, public transportation, social and cultural access, and family services?

The project also examines spatial differences hidden behind municipal averages, including inequalities in access to services, transportation, and housing opportunities.

Rather than claiming to identify the universally best city, the index demonstrates how measured conditions can be combined through an explicitly subjective evaluation framework.

## Study area

Five municipalities participate in the ranking:

- Delft
- Den Haag (The Hague)
- Leiden
- Rotterdam
- Utrecht

**Amsterdam is included as an unscored contextual benchmark.**

The study uses official municipal boundaries and neighborhood-level (*buurt*) geography. Cities are evaluated as entire municipalities rather than only their historic centers or most desirable neighborhoods.

## Final results

The five categories each contribute **20%** to the overall index.

Each municipality receives a relative position from 1 (best among the five) to 5 within each category. The overall ranking is determined by the average of these five category positions, with documented tiebreakers.

| Overall rank | Municipality | Walkable Access | Housing Affordability | Public Transportation | Social & Cultural Access | Family Services | Mean rank |
|---:|---|---:|---:|---:|---:|---:|---:|
| **1** | **Den Haag** | 1 | 3 | 1 | 1 | 1 | **1.40** |
| **2** | **Delft** | 3 | 1 | 5 | 2 | 2 | **2.60** |
| **3** | **Rotterdam** | 2 | 2 | 3 | 5 | 3 | **3.00** |
| **4** | **Utrecht** | 5 | 5 | 2 | 4 | 4 | **4.00** |
| **5** | **Leiden** | 4 | 4 | 4 | 3 | 5 | **4.00** |

**Interpretation:** Den Haag performs particularly strongly under the selected indicators and weights, finishing first in four of the five categories. Delft performs strongly on housing affordability and family-service accessibility. Rotterdam performs relatively well on walkable access and housing affordability.

Utrecht and Leiden have identical mean category ranks. Utrecht places fourth under the published tiebreaking rules because it has one second-place category finish, while Leiden has none.

**Important:** These are relative rankings within a selected group of five municipalities. A fifth-place ranking does not necessarily mean that a city performs poorly in absolute terms.

Category positions also do not indicate the magnitude of differences between municipalities. For example, Rotterdam and Delft have identical mean indicator ranks in Walkable Access (2.50). Rotterdam ranks higher under the predefined tiebreaker because its mean underlying amenity distance is approximately 7 meters shorter. This should not be interpreted as evidence of a substantial difference in real-world walkability.

### Final category scoreboard

The primary summary figure combines all five category rankings with the overall results.

![Final Randstad Living Index category scoreboard](outputs/final_scoreboard/21_category_scoreboard.png)

[View the full-resolution category scoreboard (PDF)](outputs/final_scoreboard/21_category_scoreboard.pdf)

### Five cities, five different profiles

The companion visualization summarizes each municipality's relative strengths and trade-offs, illustrating how different urban priorities can lead to different interpretations of the results.

![Five Randstad Cities, Five Different Profiles](outputs/final_scoreboard/22_city_strengths_tradeoffs.png)

[View the city profiles (PDF)](outputs/final_scoreboard/22_city_strengths_tradeoffs.pdf)

### Downloadable analytical results

- [Final city ranking (CSV)](outputs/final_scoreboard/21_final_city_scoreboard.csv)
- [Category ranking details (CSV)](outputs/final_scoreboard/21_category_rank_details.csv)
- [Individual indicator values and ranks (CSV)](outputs/final_scoreboard/21_indicator_rank_details.csv)
- [Ranking sensitivity analysis (CSV)](outputs/final_scoreboard/21_weight_sensitivity.csv)
- [Tiebreaking audit (CSV)](outputs/final_scoreboard/21_rank_tiebreakers.csv)
- [City strengths and trade-offs (CSV)](outputs/final_scoreboard/22_city_strengths_tradeoffs.csv)
- [Final methodology snapshot (TXT)](outputs/final_scoreboard/21_methodology_snapshot.txt)

## The five categories

| Category | Weight | Operational definition |
|---|---:|---|
| **Walkable Access** | 20% | Residential proximity to supermarkets, daily-goods shops, GP practices, and pharmacies |
| **Housing Affordability** | 20% | Mean sold-home transaction price relative to median disposable household income |
| **Public Transportation** | 20% | Frequent-service accessibility, scheduled service per resident, and off-peak availability |
| **Social & Cultural Access** | 20% | Residential proximity to cafés, restaurants, libraries, museums, cinemas, and performing-arts venues |
| **Family Services** | 20% | Residential proximity to childcare facilities, primary schools, and secondary schools |

The category selection and equal weights reflect a particular set of lifestyle priorities. They are not intended as universal definitions of urban livability.

Environmental sustainability is **not independently scored** in this release. Some measured urban conditions may support lower-car lifestyles, but the index does not directly measure emissions, air quality, or green-space provision.

## GIS maps

Five thematic GIS maps were produced in QGIS.

[**Browse the GIS maps (PDF)**](GIS%20Maps/)

They examine:

1. Neighborhood proximity to public transportation.
2. Overlapping gaps in GP and transit accessibility.
3. Housing values and neighborhood income composition.
4. Housing values and the presence of families.
5. Social and cultural venue concentration.

These maps illustrate spatial patterns and inequalities. They are supporting analyses rather than direct components of the final numerical ranking.

## R visualizations

The project includes quantitative comparison charts, supporting accessibility and transport figures, and the final scoreboard and city-profile graphics.

[**Browse the R visualizations (PNG and PDF)**](R%20Plots/)

### City comparison charts

These figures present underlying municipal measurements used to assess urban living conditions.

- [Everyday access across the Randstad](R%20Plots/walkable_access_2024.png)
- [Housing affordability across the Randstad](R%20Plots/housing_affordability_2024.png)
- [Social and cultural access across the Randstad](R%20Plots/social_cultural_access_2024.png)
- [Family services across the Randstad](R%20Plots/family_services_2024.png)
- [Rail accessibility across the Randstad](R%20Plots/rail_access_2024.png)

### Additional analytical figures

Supporting figures examine café accessibility, rail-station accessibility, transit coverage and service intensity, and Saturday transit service.

The final composite scoreboard and city profiles are presented separately in the Final results section above.

Together, these figures retain the original quantitative measurements alongside the composite ranking, rather than presenting city positions without supporting evidence.

## Data and methodology

The project combines **Statistics Netherlands (CBS)** municipal and neighborhood data with processed scheduled public transport data.

### QGIS

- Geographic data preparation.
- Neighborhood and municipal spatial comparisons.
- Geographic joins, proximity analysis, and thematic maps.

### R

- Population-weighted municipal accessibility summaries.
- Data validation and indicator ranking.
- GTFS service-frequency analysis.
- Equal-weight composite ranking and sensitivity analysis.
- Publication-quality figures.

Accessibility indicators use neighborhood residential population weights. Consequently, uninhabited industrial and port neighborhoods are not treated as equally important as residential neighborhoods when calculating municipal accessibility averages.

The primary accessibility indicators come from CBS 2024 geography and associated published proximity fields. The public transport analysis uses processed 2027 schedules with 2024 population geography.

See:

- [**Full methodology**](METHODOLOGY.md)
- [**Data sources and provenance**](SOURCES.md)

## Reproducibility

The repository includes the R scripts used for analysis, validation, ranking, and visualization.

[**Browse the R scripts**](scripts/)

The final composite ranking is implemented in:

[`scripts/21_final_randstad_living_index.R`](scripts/21_final_randstad_living_index.R)

The city strengths and trade-offs visualization is implemented in:

[`scripts/22_city_strengths_tradeoffs.R`](scripts/22_city_strengths_tradeoffs.R)

Script 21 calculates category and overall rankings, produces the final scoreboard, and exports the associated analytical tables. Script 22 uses those results to generate the city-profile visualization.

### Running the final analysis in R

The final ranking and city-profile figures can be regenerated from the five derived category inputs now included in this repository.

The scripts use project-relative paths and should be run from the repository root.

**Step 1: Install the required R packages**

```r
install.packages(c("ggplot2", "patchwork"))
```

**Step 2: Verify the five required input datasets**

The following files are required:

- `outputs/final datasets/walkable_access_2024.csv`
- `outputs/final datasets/housing_affordability_2024.csv`
- `outputs/final datasets/social_cultural_access_2024.csv`
- `outputs/final datasets/family_services_2024.csv`
- `outputs/transit_final/19_final_transit_ranking.csv`

Run this check in R from the repository root:

```r
required_inputs <- c(
  "outputs/final datasets/walkable_access_2024.csv",
  "outputs/final datasets/housing_affordability_2024.csv",
  "outputs/final datasets/social_cultural_access_2024.csv",
  "outputs/final datasets/family_services_2024.csv",
  "outputs/transit_final/19_final_transit_ranking.csv"
)

missing_inputs <- required_inputs[
  !file.exists(required_inputs)
]

if (length(missing_inputs) > 0) {
  stop(
    "Missing required input files:\n",
    paste(missing_inputs, collapse = "\n")
  )
}

cat("All five final-analysis input files found.\n")
```

**Step 3: Generate the final ranking and city profiles**

```r
source("scripts/21_final_randstad_living_index.R")
source("scripts/22_city_strengths_tradeoffs.R")
```

The scripts write their final analytical outputs and visualizations to:

`outputs/final_scoreboard/`

The ranking uses equal category weights and documented tiebreaking rules. Script 22 reads the final scoreboard generated by Script 21.

### Reproducibility scope

The five derived category inputs required by the final ranking scripts are published in the repository. This makes the final ranking and city-profile generation workflow available for reproduction from those processed datasets.

However, full upstream reproduction requires additional source data, intermediate processing steps, and software dependencies, including the original CBS, geographic, and GTFS datasets.

The GTFS source provenance is not yet fully documented. The original feed publisher, retrieval date, and version should be verified before claiming complete source-to-output reproducibility.

The published scripts and results should therefore not be interpreted as a fully self-contained, independently verified reconstruction of every upstream analytical step.

## Limitations

This is an exploratory, preference-based portfolio project, not an official government livability index.

The most important limitations are:

- **Relative comparisons:** A position of 5 means last within the five selected municipalities, not objectively poor quality.
- **Ranking precision:** Category ranks are ordinal and do not measure the magnitude of differences between cities. Small differences may determine tiebreakers without implying substantial real-world differences.
- **Proxy measures:** Proximity to the nearest service does not establish quality, choice, capacity, affordability, or pedestrian comfort.
- **Housing:** Mean sold-home price divided by median household income is not a direct measure of mortgage eligibility or rental affordability.
- **Transit:** Stop-level scheduled departures are not unique journeys, and geographic proximity does not guarantee useful destination access.
- **Population aggregation:** Municipal averages conceal neighborhood inequalities and differences between individual households.
- **Different reference years:** CBS indicators and GTFS schedules are not all drawn from the same period.
- **Subjective weighting:** Equal category weights and indicator selections reflect analytical choices.
- **Scope:** The conclusions apply only to the five selected municipalities and the indicators measured.

The ranking sensitivity analysis examines how overall positions change when category weights are varied. These scenarios test selected alternative weightings rather than every possible combination of preferences.

## Project purpose

The Randstad Living Index was developed as an independent GIS and quantitative research exercise in urban geography.

It demonstrates data preparation, spatial analysis, statistical comparison, visualization, methodological transparency, and critical interpretation of urban indicators.

The larger objective is to understand how accessibility, housing, transport, and everyday services shape different opportunities for urban living in the Netherlands.

**Tools:** QGIS, R, `sf`, `ggplot2`, `patchwork`, and GTFS data processing.

**Sources:** Statistics Netherlands (CBS), official Dutch geographic data, and scheduled public transport datasets.
