
# Data Sources — Randstad Living Index

## Overview

The Randstad Living Index uses official Dutch statistical and geographic datasets alongside processed public transport timetable data.

This document records the sources, reference periods, transformations, and limitations of the five-category comparison.

The five ranked municipalities are Delft, Den Haag, Leiden, Rotterdam, and Utrecht. Amsterdam is included as an unscored benchmark.

## 1. Primary source inventory

| Dataset | Provider | Reference period | Analytical purpose |
|---|---|---|---|
| Wijk- en Buurtkaart 2024, version 3 | CBS | 2024 | Municipal boundaries, neighborhood geography, population, proximity indicators |
| Proximity to amenities and services | CBS | 2024 data release | Walkable Access, Social & Cultural Access, Family Services |
| Existing homes sold: mean transaction price | CBS StatLine 83625NED | 2024 | Housing Affordability |
| Median disposable household income | CBS StatLine 86380NED | 2024 observations, 2026 municipality classification | Housing Affordability |
| OVapi Netherlands GTFS feed, version 9800 | OVapi | Feed validity: December 25, 2026 to December 11, 2027 | Public Transportation |

Different source years are retained and documented rather than presented as simultaneous observations.

## 2. CBS neighborhood and municipality data

**Provider:** Statistics Netherlands (Centraal Bureau voor de Statistiek, CBS).

**Dataset:** Wijk- en Buurtkaart 2024, version 3.

**Official information:**

- [CBS Wijk- en Buurtkaart documentation](https://www.cbs.nl/nl-nl/dossier/nederland-regionaal/geografische-data/wijk-en-buurtkaart)
- [CBS Open Data portal](https://opendata.cbs.nl/)

The study uses six municipalities and 978 neighborhood records in its processed working dataset.

The municipal codes are:

| Municipality | CBS code | Scoring |
|---|---|---|
| Delft | GM0503 | Ranked |
| Den Haag | GM0518 | Ranked |
| Leiden | GM0546 | Ranked |
| Rotterdam | GM0599 | Ranked |
| Utrecht | GM0344 | Ranked |
| Amsterdam | GM0363 | Benchmark only |

The data are processed using R and QGIS.

Where required, spatial operations use Amersfoort / RD New (EPSG:28992).

### Population-weighted aggregation

For the CBS accessibility indicators, municipal distances are estimated from neighborhood-level distances using residential population as the weight.

Only neighborhoods with valid positive population and valid nonnegative indicator measurements are included.

This prevents uninhabited neighborhoods, including large industrial or port areas, from receiving the same weight as populated neighborhoods.

The population-weighted estimates are compared with the reported CBS municipal measurements as a quality-control check.

The derived accessibility CSVs include:

- Estimated distance in kilometers.
- Official municipal distance in kilometers.
- Difference between estimated and official values.
- Population coverage percentage.
- Number of valid neighborhoods.

Population coverage refers to the population represented by valid observations. It is not the percentage of residents within a particular walking distance.

## 3. Walkable Access

**Source:** CBS 2024 neighborhood proximity attributes.

Four indicators are included:

1. Distance to the nearest large supermarket.
2. Distance to the nearest other daily-goods shop.
3. Distance to the nearest GP practice.
4. Distance to the nearest pharmacy.

**Processed dataset:**

`outputs/final datasets/walkable_access_2024.csv`

**Main analytical scripts:**

- `scripts/01_audit_cbs_exports.R`
- `scripts/04_walkable_access.R`
- `scripts/21_final_randstad_living_index.R`

The indicator measurements represent CBS road-network proximity, not verified pedestrian routes.

They do not directly measure sidewalk quality, intersection density, crossing safety, or the attractiveness of walking.

## 4. Housing Affordability

The housing indicator is constructed from two CBS statistical series.

### 4.1 Existing-home sale prices

**Provider:** CBS StatLine.

**Table:** 83625NED.

**Reference year:** 2024.

**Link:**

https://opendata.cbs.nl/statline/#/CBS/nl/dataset/83625NED/table

The project uses the mean transaction price of existing homes sold, by municipality.

### 4.2 Disposable household income

**Provider:** CBS StatLine.

**Table:** 86380NED.

**Reference year:** 2024 observations, using the table's 2026 municipality classification.

**Link:**

https://opendata.cbs.nl/statline/#/CBS/nl/dataset/86380NED/table

The selected income measure is median annual disposable income for private households excluding student households.

Where reported in thousands of euros, values are converted to euros.

### 4.3 Derived affordability measure

The affordability ratio is:

**Mean sold-home price / median disposable household income**

A lower ratio is interpreted as relatively more affordable.

**Processed dataset:**

`outputs/final datasets/housing_affordability_2024.csv`

**Main analytical scripts:**

- `scripts/05_housing_affordability.R`
- `scripts/21_final_randstad_living_index.R`

This ratio is a descriptive indicator. It does not measure rental affordability, mortgage eligibility, interest rates, household wealth, or the distribution of dwelling sizes.

## 5. Public Transportation

**Source type:** General Transit Feed Specification (GTFS) timetable data.

**Feed publisher:** OVapi.

**Publisher website:** http://www.ovapi.nl

**Feed identifier:** NL.

**Feed version:** 9800.

**Feed language:** Dutch (`nl`).

**Feed validity period:** December 25, 2026 to December 11, 2027.

**Original local archive:**

`data/raw/GTFS_Netherlands/mdb-1077-202612260130.zip`

**Archive size:** Approximately 235.2 MB as displayed in macOS Finder.

**Local archive date:** December 26, 2026.

**Format documentation:**

https://gtfs.org/documentation/schedule/reference/

### Original feed provenance

The original GTFS archive was retained locally under the filename:

`mdb-1077-202612260130.zip`

Its internal `feed_info.txt` contains the following metadata:

| Field | Verified value |
|---|---|
| `feed_publisher_name` | OVapi |
| `feed_id` | NL |
| `feed_publisher_url` | http://www.ovapi.nl |
| `feed_lang` | nl |
| `feed_start_date` | 20261225 |
| `feed_end_date` | 20271211 |
| `feed_version` | 9800 |

These values were verified directly from the archived feed metadata.

The archive filename follows a pattern consistent with Mobility Database feed identifiers, but the original distribution page and exact download URL have not been independently confirmed.

The December 26, 2026 date is supported by the locally retained archive and its filename. It should not be interpreted as an independently verified download timestamp.

The feed validity period describes the timetable coverage represented by the source feed. It does not imply that every route operates throughout that entire period.

**Provenance limitation:** The publisher, feed identifier, version, validity period, and local source archive are documented. However, the original download endpoint remains unverified. Full source-to-output reproduction would require obtaining the same feed version and reproducing the upstream GTFS processing steps.

### Derived stop-frequency dataset

`data/processed/gtfs_stop_frequency_2027.csv`

It includes:

- Stop identifiers and coordinates.
- Stop names and parent-station information.
- Transport mode information.
- Scheduled departures for weekday morning.
- Scheduled departures for weekday evening.
- Scheduled departures for Saturday midday.
- Departures per hour for each period.

The project's processed timetable dataset contains 14,206 stop records in the wider regional network.

### Transit accessibility methodology

The analysis uses:

- Neighborhood representative points.
- Residential population weighting.
- Straight-line distances to stops.
- A 500-meter accessibility threshold.
- A frequent-service threshold of four scheduled departures per hour.

Transit service intensity is expressed as scheduled stop-level departures per hour per 1,000 municipal residents.

These are supply and proximity measures, not door-to-door accessibility or observed passenger use.

A vehicle may be counted at multiple stops along its route. Consequently, the stop-level departure count should not be interpreted as the number of distinct vehicles or journeys.

### Final transit dimensions

| Dimension | Weight within transit |
|---|---:|
| Frequent-stop accessibility | 40% |
| Service intensity per resident | 40% |
| Evening/weekend availability | 20% |

The resulting transit category contributes 20% to the final five-category Living Index.

**Main analytical scripts:**

- `scripts/09_gtfs_transit_audit.R`
- `scripts/10_gtfs_active_services.R`
- `scripts/11_gtfs_stop_frequency.R`
- `scripts/18_transit_service_audit.R`
- `scripts/19_final_transit_ranking.R`
- `scripts/plot_transit_final.R`
- `scripts/21_final_randstad_living_index.R`

**Final transit ranking input:**

`outputs/transit_final/19_final_transit_ranking.csv`

The analysis combines 2027 scheduled service with 2024 population geography and is not a single-year observational dataset.

## 6. Social & Cultural Access

**Source:** CBS 2024 neighborhood proximity attributes.

Six indicators are included:

1. Cafés.
2. Restaurants.
3. Libraries.
4. Museums.
5. Cinemas.
6. Performing-arts venues.

**Processed dataset:**

`outputs/final datasets/social_cultural_access_2024.csv`

**Main analytical scripts:**

- `scripts/06_social_cultural_access.R`
- `scripts/21_final_randstad_living_index.R`

The category measures proximity to selected amenities.

It does not directly measure venue density per capita, opening hours, cultural quality, nightlife intensity, or social participation.

The broader term "Liveliness" was therefore replaced with "Social & Cultural Access" in the final methodology.

## 7. Family Services

**Source:** CBS neighborhood proximity attributes in the 2024 study dataset.

Three indicators are included:

1. Childcare facilities.
2. Primary schools.
3. Secondary schools.

**Processed dataset:**

`outputs/final datasets/family_services_2024.csv`

**Main analytical scripts:**

- `scripts/07_family_services.R`
- `scripts/21_final_randstad_living_index.R`

The indicators measure proximity for the general residential population.

They do not measure service capacity, school quality, childcare fees, admission eligibility, or demand among households with children.

School indicators may have source-specific academic-year definitions. Their precise vintage should be interpreted according to the underlying CBS metadata rather than assumed to represent a single calendar-year observation.

## 8. Supporting geographic and statistical analyses

The repository also contains GIS maps and R figures that explore relationships not directly included in the composite score.

Examples include:

- Rail accessibility.
- GP and transit access gaps.
- Neighborhood income and housing values.
- Family household presence and housing pressure.
- Social and cultural venue concentration.
- Weekday and weekend transit service.

These outputs provide context and spatial interpretation. They are not additional weighted categories.

## 9. Derived data and reproducibility

The final ranking script is:

`scripts/21_final_randstad_living_index.R`

It reads the derived input datasets and performs:

1. Input validation.
2. Indicator ranking.
3. Category ranking.
4. Equal-weight overall aggregation.
5. Tiebreaking.
6. Weight sensitivity analysis.
7. CSV and figure export.

Final outputs are written to:

`outputs/final_scoreboard/`

The ranking can be reproduced from the published derived input tables.

Full end-to-end reproduction of the upstream datasets requires the original CBS geographic exports, selected CBS StatLine extracts, and source GTFS feeds.

The original GTFS archive is retained locally but is not included among the published final-ranking inputs.

The repository distinguishes between official input observations, processed analytical datasets, and preference-based ranking decisions.

## 10. Data exclusions

The finalized five-category index does not independently score:

- Air quality.
- Green-space accessibility.
- Greenhouse gas emissions.
- Rental affordability.
- Crime or perceived safety.
- Nightlife opening hours.
- School quality.
- Employment opportunities.
- Airport connectivity.

These may be important dimensions of urban living, but they are outside the operational scope of this release.

Environmental sustainability was considered in an earlier proposal but was replaced by Family Services in the final data-driven framework.

## 11. Interpretation and limitations

The project uses objective measurements but subjective indicator selection and weighting.

A city's final position is a relative result within the selected group, not a universal assessment of its quality of life.

Municipal averages conceal neighborhood-level variation.

Different reference years, geographic approximations, missing variables, and proxy indicators should be considered when interpreting the results.

For a full explanation of the scoring method, see [METHODOLOGY.md](METHODOLOGY.md).

For the main project overview and results, see [README.md](README.md).
