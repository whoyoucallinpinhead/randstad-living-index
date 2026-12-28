
# Randstad Living Index

### A preference-based GIS and R comparison of urban living conditions in the Netherlands

**Status: Five-category index completed | GIS maps, R figures, methodology, and underlying results available**

## About the project

What makes one city a better place to live than another?

The answer depends on both measurable urban conditions and the priorities of the person making the decision.

The **Randstad Living Index** is an independent GIS and R project comparing five Dutch municipalities through a transparent, preference-based ranking system.

The central research question is:

> Which of five selected Randstad municipalities performs best across walkable access, housing affordability, public transportation, social and cultural access, and family services?

The project also examines the spatial differences hidden behind municipal averages, including inequalities in access to services, transportation, and housing opportunities.

Rather than claiming to identify the universally best city, the index demonstrates how objectively measured conditions can be combined through an explicitly subjective evaluation framework.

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

Each municipality receives a relative position from 1 (best among the five) to 5 within each category. The overall ranking is determined by the average of these five category positions.

| Overall rank | Municipality | Walkable Access | Housing Affordability | Public Transportation | Social & Cultural Access | Family Services | Mean rank |
|---:|---|---:|---:|---:|---:|---:|---:|
| **1** | **Den Haag** | 1 | 3 | 1 | 1 | 1 | **1.40** |
| **2** | **Delft** | 3 | 1 | 5 | 2 | 2 | **2.60** |
| **3** | **Rotterdam** | 2 | 2 | 3 | 5 | 3 | **3.00** |
| **4** | **Utrecht** | 5 | 5 | 2 | 4 | 4 | **4.00** |
| **5** | **Leiden** | 4 | 4 | 4 | 3 | 5 | **4.00** |

**Interpretation:** Den Haag performs particularly strongly under the selected indicators and weights, finishing first in four of the five categories. Delft performs strongly on housing affordability and family-service accessibility. Rotterdam performs relatively well on walkable access and housing affordability.

Utrecht and Leiden have identical mean category ranks. Utrecht places fourth under the published tiebreaking rules because it has a second-place category finish.

**Important:** These are relative rankings within a selected group of five municipalities. A fifth-place walkability ranking does not mean that a city has poor walkability in absolute terms.

### Final category scoreboard

![Final Randstad Living Index category scoreboard](outputs/final_scoreboard/21_category_scoreboard.png)

[View the full-resolution category scoreboard (PDF)](outputs/final_scoreboard/21_category_scoreboard.pdf)

### Overall ranking

![Overall Randstad Living Index ranking](outputs/final_scoreboard/21_overall_ranking.png)

[View the overall ranking (PDF)](outputs/final_scoreboard/21_overall_ranking.pdf)

### Downloadable analytical results

- [Final city ranking (CSV)](outputs/final_scoreboard/21_final_city_scoreboard.csv)
- [Category ranking details (CSV)](outputs/final_scoreboard/21_category_rank_details.csv)
- [Individual indicator values and ranks (CSV)](outputs/final_scoreboard/21_indicator_rank_details.csv)
- [Ranking sensitivity analysis (CSV)](outputs/final_scoreboard/21_weight_sensitivity.csv)
- [Tiebreaking audit (CSV)](outputs/final_scoreboard/21_rank_tiebreakers.csv)

## The five categories

| Category | Weight | Operational definition |
|---|---:|---|
| **Walkable Access** | 20% | Residential proximity to supermarkets, daily-goods shops, GP practices, and pharmacies |
| **Housing Affordability** | 20% | Mean sold-home transaction price relative to median disposable household income |
| **Public Transportation** | 20% | Frequent-service accessibility, scheduled service per resident, and evening/weekend availability |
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

Nine analytical figures were produced in R, including five updated high-resolution comparison charts and four supporting accessibility and transport analyses.

[**Browse all R visualizations (PNG and PDF)**](R%20Plots/)

### Updated city comparison charts

These figures present the underlying municipal measurements used to assess urban living conditions.

- [Everyday access across the Randstad](R%20Plots/walkable_access_2024.png)
- [Housing affordability across the Randstad](R%20Plots/housing_affordability_2024.png)
- [Social and cultural access across the Randstad](R%20Plots/social_cultural_access_2024.png)
- [Family services across the Randstad](R%20Plots/family_services_2024.png)
- [Rail accessibility across the Randstad](R%20Plots/rail_access_2024.png)

### Additional analytical figures

The four retained PDF figures examine café accessibility, rail-station accessibility, transit coverage and service intensity, and Saturday transit service.

The two final ranking graphics are presented separately in the Final results section above.

The purpose of these figures is to retain the original quantitative measurements alongside the composite ranking, rather than presenting city positions without supporting evidence.

## Data and methodology

The project combines **Statistics Netherlands (CBS)** municipal and neighborhood data with processed scheduled public transport data.

Main analytical components:

**QGIS**
- Geographic data preparation.
- Neighborhood and municipal spatial comparisons.
- Geographic joins, proximity analysis, and thematic maps.

**R**
- Population-weighted municipal accessibility summaries.
- Data validation and indicator ranking.
- GTFS service-frequency analysis.
- Equal-weight composite ranking and sensitivity analysis.
- Publication-quality figures.

Accessibility indicators use neighborhood residential population weights. Consequently, uninhabited industrial and port neighborhoods are not treated as equally important as residential neighborhoods when calculating municipal accessibility averages.

The primary accessibility indicators come from the CBS 2024 geography and associated published proximity fields. The public transport analysis uses processed 2027 schedules with 2024 population geography.

See:

- [**Full methodology**](METHODOLOGY.md)
- [**Data sources and provenance**](SOURCES.md)

## Reproducibility

The final ranking procedure is implemented in:

[`scripts/21_final_randstad_living_index.R`](scripts/21_final_randstad_living_index.R)

It reads the published derived input tables and regenerates the final rankings, sensitivity analysis, and graphics.

The final scoring procedure is reproducible from these inputs. Recreating the upstream geographic and GTFS datasets from scratch also requires the original source data and processing workflows.

### Running the final analysis in R

From the repository root, with the published input tables in their documented folders:

```r
install.packages("ggplot2")
source("scripts/21_final_randstad_living_index.R")
```

Outputs are saved to `outputs/final_scoreboard/`.

## Limitations

This is an exploratory, preference-based portfolio project, not an official government livability index.

The most important limitations are:

- **Relative comparisons:** A position of 5 means last within the five selected municipalities, not objectively poor quality.
- **Proxy measures:** Proximity to the nearest service does not establish quality, choice, capacity, affordability, or pedestrian comfort.
- **Housing:** Mean sold-home price divided by median household income is not a direct measure of mortgage eligibility or rental affordability.
- **Transit:** Stop-level scheduled departures are not unique journeys, and geographic proximity does not guarantee useful destination access.
- **Population aggregation:** Municipal averages conceal neighborhood inequalities and differences between individual households.
- **Different reference years:** CBS indicators and GTFS schedules are not all drawn from the same period.
- **Subjective weighting:** Equal category weights and indicator selections reflect analytical choices.
- **Scope:** The conclusions apply only to the five selected municipalities and the indicators measured.

The ranking sensitivity analysis examines how overall positions change when category weights are varied.

## Project purpose

The Randstad Living Index was developed as an independent GIS and quantitative research exercise in urban geography.

It demonstrates data preparation, spatial analysis, statistical comparison, visualization, methodological transparency, and critical interpretation of urban indicators.

The larger objective is to understand how accessibility, housing, transport, and everyday services shape different opportunities for urban living in the Netherlands.

**Tools:** QGIS, R, `sf`, `ggplot2`, and GTFS data processing.

**Sources:** Statistics Netherlands (CBS), official Dutch geographic data, and scheduled public transport datasets.
