
# Randstad Living Index
### An exploratory GIS and R comparison of urban living conditions in the Netherlands

**Project status:** Spatial analysis and visualizations published | Composite city rankings in development

## About the project

What makes one city a better place to live than another?

The answer depends partly on measurable conditions, such as access to public transportation, housing costs, nearby amenities, and environmental quality. But it also depends on personal preferences: whether someone values walkability over living space, nightlife over quiet surroundings, or affordability over proximity to major employment centers.

The **Randstad Living Index** explores this distinction by combining publicly available spatial and statistical data with an explicitly subjective framework for evaluating urban livability.

Rather than claiming to identify the objectively *best* city, the project asks:

**Which cities in the Dutch Randstad perform best according to a particular set of lifestyle preferences, and what spatial inequalities become visible when we examine the underlying data?**

The project uses QGIS and R to investigate urban accessibility, mobility, housing, and amenities across six municipalities:

- Amsterdam
- Delft
- Den Haag (The Hague)
- Leiden
- Rotterdam
- Utrecht

Amsterdam is included as a contextual benchmark but is not intended to participate in the final composite ranking.

## Research philosophy: Objective data, subjective priorities

The central principle of this project is that **data-driven evaluation is not the same as value-neutral evaluation**.

The analysis prioritizes reproducible measurements from official Dutch statistical and geographic sources, supplemented by other relevant datasets where necessary.

However, the definition of livability is intentionally subjective.

The decision to prioritize walkability, affordable housing, public transportation, lively neighborhoods, and environmental sustainability reflects the author's personal interests in sustainable urbanism and everyday urban life.

Several methodological decisions necessarily involve judgment, including:

- Which dimensions of livability deserve consideration.
- How each dimension is operationalized using available indicators.
- Whether indicators should be measured at municipal or neighborhood level.
- How different measurements should be normalized and compared.
- How indicators should be weighted in a composite score.
- How to interpret missing data and spatial inequalities.

These decisions are not hidden assumptions. They are part of the research design and should be open to scrutiny.

**The objective is not to eliminate subjectivity, but to make it transparent while maintaining analytical rigor.**

## Proposed livability framework

The final comparison is designed around five equally weighted dimensions:

| Dimension | What it seeks to evaluate | Proposed weight |
|---|---|---|
| Walkability | Access to everyday destinations and pedestrian-oriented urban environments | 20% |
| Affordability & value | Housing costs relative to the opportunities and amenities available | 20% |
| Public transportation | Access to and availability of useful transit services | 20% |
| Liveliness | Access to cafés, cultural activities, social venues, and other urban amenities | 20% |
| Sustainability & environment | Environmental conditions, access to greenery, and opportunities for lower-carbon living | 20% |

**These are proposed weights, not completed city scores.** The final scoreboard will be published once indicator definitions, data availability, normalization, and aggregation have been validated.

## GIS maps

Five thematic maps have been produced using QGIS to explore spatial variation across the study area.

[**Browse the GIS maps (PDF)**](GIS%20Maps/)

The maps examine:

1. Neighborhood proximity to public transit.
2. Overlapping gaps in GP and transit accessibility.
3. Housing values and neighborhood income composition.
4. Housing values and the presence of families.
5. Social and cultural venue concentration.

These maps are exploratory analyses, not direct measurements of overall livability. They help identify patterns and potential inequalities that municipal averages may conceal.

## R visualizations

Nine additional figures have been produced in R to compare accessibility, services, housing, and urban amenities across the Randstad.

[**Browse the R plots (PDF)**](R%20Plots/)

Topics include everyday accessibility, café accessibility, family services, housing affordability, railway accessibility, public transportation coverage, weekend service availability, and social and cultural amenities.

The visualizations complement the GIS maps by examining differences between municipalities and, where applicable, between types of destinations or services.

## Data and analytical approach

The project draws primarily on official Dutch statistical and geographic data, including neighborhood-level information from **Statistics Netherlands (CBS)**.

Other data sources are used where official statistical datasets do not provide the necessary detail, particularly for public transportation and destination accessibility.

The analytical workflow combines:

**QGIS**
- Spatial data preparation and geographic visualization.
- Neighborhood-level spatial analysis.
- Geographic joins and accessibility measurements.
- Thematic mapping and cartographic presentation.

**R**
- Data preparation and statistical summaries.
- Municipal comparisons.
- Indicator analysis.
- Data visualization and presentation.

The full methodology and source inventory will be documented separately, including data vintages, indicator definitions, geographic units, calculation procedures, and limitations.

## Important limitations

This project is an exploratory portfolio analysis rather than an official government livability index.

Several limitations should inform interpretation:

**Subjective framework:** The selected dimensions and proposed weights reflect personal preferences. Other individuals may reasonably prioritize different qualities.

**Geographic scope:** Only six municipalities are included. They are not necessarily representative of all Dutch cities, and Amsterdam is treated separately in the planned ranking.

**Spatial aggregation:** Neighborhood-level averages may conceal substantial differences between individual residents and households.

**Accessibility measures:** Geographic proximity does not necessarily capture service quality, affordability, capacity, travel time, or individual mobility constraints.

**Data availability:** Indicators may rely on different reference years, geographic resolutions, and providers. Not every desired dimension can be measured equally well.

**Composite scoring:** Normalization and weighting choices can influence rankings. The final scoreboard should therefore be interpreted as a preference-based comparison, not a universal measure of urban quality of life.

## Next steps

The next stage of the project will focus on translating the exploratory analysis into a transparent city comparison framework.

Planned additions include:

- A documented inventory of data sources and methodological choices.
- A city-by-city scoreboard across the five livability dimensions.
- A reproducible scoring procedure implemented in R.
- Visual summaries of overall and category-specific rankings.
- Sensitivity checks examining how alternative weights affect the results.
- Refinements to selected cartographic layouts and visualizations.

## Project purpose

This independent project was developed as an opportunity to apply GIS, quantitative analysis, and data visualization to questions in urban geography and sustainable urban development.

It is intended both as a practical research exercise and as a portfolio demonstrating spatial analytical skills, critical engagement with data, and the communication of urban research findings.

The project will continue to evolve as the analytical methods and final comparisons are refined.
