
# Methodology — Randstad Living Index

## 1. Research design

The Randstad Living Index is an exploratory spatial analysis of urban living conditions in six Dutch municipalities: Amsterdam, Delft, Den Haag, Leiden, Rotterdam, and Utrecht.

The project combines quantitative spatial data with an explicitly preference-based conception of urban livability.

Its central methodological distinction is between **measurable urban characteristics** and **subjective judgments about which characteristics matter most**.

The data can be collected and analyzed systematically, but the choice of indicators, classification thresholds, geographic units, and relative importance of different urban qualities involves judgment.

The project therefore aims for transparency and reproducibility rather than claiming to produce a universal ranking of the best cities.

## 2. Geographic scope

The study covers six municipalities in the Randstad.

The municipality is the primary unit for city-level comparison, while CBS neighborhoods (*buurten*) are used for finer-grained spatial analysis where suitable data are available.

Amsterdam serves as a contextual benchmark and is excluded from the proposed final composite ranking.

Neighborhood-level findings should not automatically be interpreted as characteristics of individual residents.

## 3. Analytical tools

### QGIS

QGIS is used for geographic data management, spatial joins, neighborhood-level analysis, thematic mapping, and map production.

The spatial workflow uses the Dutch national coordinate reference system, **Amersfoort / RD New (EPSG:28992)**.

### R

R is used for data processing, statistical summaries, comparisons between municipalities, and the production of analytical visualizations.

Where indicators are ultimately incorporated into a composite score, their calculations and normalization should be reproducible through documented R code.

## 4. Spatial analyses

### Public transport proximity

Neighborhood-level public transport access is examined using distances to transit stops.

One published analysis distinguishes neighborhoods within 400 metres of a stop, those between 400 and 800 metres, and neighborhoods farther than 800 metres. The latter are further distinguished by population size.

These thresholds are analytical screening categories rather than universal standards of adequate public transport accessibility.

### Overlapping accessibility disadvantages

A separate exploratory analysis identifies neighborhoods potentially experiencing both poorer GP accessibility and weaker access to frequent public transport.

The map's screening rules identify a GP accessibility gap of at least 0.5 km above the relevant municipal mean and a transit gap exceeding 800 metres from a stop averaging at least four scheduled departures per hour.

These measures should not be interpreted as proof that individual residents lack healthcare or public transport access.

### Housing values and income composition

Housing values and the prevalence of lower-income households are compared geographically to identify neighborhoods where relatively high housing values coincide with a greater presence of lower-income households.

This is an area-level comparison, not a direct measure of individual housing affordability or financial hardship.

### Housing values and family presence

Neighborhood housing values are also examined in relation to the presence of households with children.

The analysis explores how different combinations of housing values and household composition vary across municipalities.

These relationships are descriptive and do not establish causal effects of housing costs on household formation.

### Social and cultural venues

The distribution of social and cultural amenities is examined using geographic venue counts and population-normalized comparisons.

Venue presence is used as a proxy for certain forms of urban liveliness, but does not capture the quality, accessibility, opening hours, affordability, or cultural relevance of individual venues.

## 5. Proposed composite index

The planned Randstad Living Index uses five dimensions:

| Dimension | Proposed weight |
|---|---:|
| Walkability | 20% |
| Affordability and value | 20% |
| Public transportation | 20% |
| Liveliness | 20% |
| Sustainability and environment | 20% |

The proposed framework reflects the author's preferences for accessible, active, socially engaging, and environmentally sustainable urban environments.

The final indicator set, normalization method, treatment of missing data, and aggregation procedure have not yet been finalized.

**No final composite scores or overall city rankings are claimed at this stage.**

## 6. Data sources and temporal coverage

The project prioritizes official Dutch statistical and geographic information, particularly Statistics Netherlands (CBS) neighborhood and municipal datasets.

Other datasets supplement official statistics where necessary, including public transport schedules and amenity locations.

Because the analyses may combine datasets from different years, reference periods and extraction dates must be recorded individually.

See [SOURCES.md](SOURCES.md) for the evolving source inventory.

## 7. Interpretation and limitations

The analyses are subject to several limitations:

- **Subjective priorities:** Different choices of indicators or weights could produce different conclusions.
- **Spatial aggregation:** Municipal and neighborhood averages may conceal within-area inequalities.
- **Proxy measurements:** Proximity to a service does not necessarily imply usable access to that service.
- **Temporal differences:** Data sources may represent different years or observation periods.
- **Coverage and completeness:** Some geographic datasets may omit informal, temporary, or newly established services.
- **Geographic boundaries:** Municipal boundaries do not necessarily reflect functional urban areas or everyday travel patterns.
- **Causal interpretation:** Observed geographic relationships should not be interpreted as causal without an appropriate research design.

## 8. Reproducibility and future improvements

The project is being developed incrementally.

Future documentation will include more precise source references, field definitions, indicator formulas, data-processing steps, and reproducible scripts where appropriate.

The proposed city scoreboard will be accompanied by a clear explanation of its normalization, weighting, aggregation, and sensitivity-testing procedures.

Selected maps may also receive further cartographic refinements without changing the underlying analytical objectives.
