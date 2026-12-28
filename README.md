Randstad Living Index
A GIS and R comparison of everyday urban living conditions in five Dutch municipalities
Project status: Five-category comparative ranking and analytical visualizations completed. This is a personal, exploratory portfolio project, not an official quality-of-life index.
Research question
How do five selected Randstad municipalities compare in access to everyday amenities, housing affordability, public transportation, social and cultural opportunities, and family services?

The project uses measured geographic and statistical characteristics to inform a deliberately preference-based comparison. Choosing which indicators deserve weight is a judgment; the underlying measurements, transformations and limitations should be open to scrutiny.
Study area
Five municipalities are ranked: Delft, Den Haag, Leiden, Rotterdam, and Utrecht. Amsterdam is included in source comparisons as an unranked benchmark, not in the final five-city ranking. Municipality boundaries, rather than only city centers, define the analysis.
The five-category framework
Each parent category contributes 20% to the overall index.
Category	Indicators used	Weight
Walkable Access	CBS road-network proximity to large supermarkets, daily-goods shops, GP practices, and pharmacies	20%
Housing Affordability	2024 mean sold-home transaction price divided by 2024 median annual disposable household income, excluding student households	20%
Public Transportation	Estimated access to frequent stops; scheduled stop-level service per 1,000 residents; evening and Saturday service	20%
Social & Cultural Access	CBS proximity to cafés, restaurants, libraries, museums, cinemas, and performing-arts venues	20%
Family Services	CBS proximity to childcare facilities, primary schools, and secondary schools	20%
Scoring: Within each category, indicators are ranked among the five municipalities, with 1 = best and 5 = worst under the stated measurement. A city's overall order is determined by its average category rank; lower is better. Category-level ties are broken by the mean original value, where comparable units permit. Overall ties are broken using the number of category finishes in first, second, and subsequent places. The scoring code documents the rules.

These relative rankings are not absolute scores out of 10 or 100. The fifth-ranked city may still perform well by international standards. See [METHODOLOGY.md](METHODOLOGY.md) for the precise calculations and sensitivity tests.
Final results
The completed five-category scoreboard and supporting data are available here:
- [**Category scoreboard (PNG)**](outputs/final_scoreboard/21_category_scoreboard.png)
- [**Overall ranking (PNG)**](outputs/final_scoreboard/21_overall_ranking.png)
- [**Updated transit comparison (PNG)**](outputs/final_scoreboard/21_transit_comparison.png)
- [Final city scoreboard (CSV)](outputs/final_scoreboard/21_final_city_scoreboard.csv)
- [Alternative category-weight rankings (CSV)](outputs/final_scoreboard/21_ranking_sensitivity.csv)
- [Family and other indicator rank details (CSV)](outputs/final_scoreboard/21_indicator_ranking_details.csv)
The graphics are also provided as PDFs in the same folder. The original measurements are preserved alongside the ranks; rank differences do not establish statistically significant differences in real-world living quality.
GIS maps and R visualizations
QGIS: [Browse the five published GIS maps](GIS%20Maps/). They explore transit proximity, overlapping GP/transit disadvantages, housing-value and income patterns, housing and family composition, and social/cultural venue concentration. Maps are descriptive spatial analyses and are not intended as direct overall city quality scores.

R: [Browse the nine published analytical figures](R%20Plots/). These examine everyday amenity proximity, housing affordability, family services, rail access, social/cultural access, transit availability and service patterns. A separate 2027 GTFS-based analysis supplies the final transit category ranking.

The existing maps and figures have been retained rather than altered to fit the eventual rankings.
Data and reproducibility
The project uses QGIS and R, principally:
- Statistics Netherlands (CBS) Wijk- en Buurtkaart 2024, version 3, for neighborhood/municipality boundaries, populations and proximity attributes.
- CBS StatLine 83625NED, for 2024 average prices of existing homes sold.
- CBS StatLine 86380NED, for 2024 median disposable household income (2026 regional classification; student households excluded in this analysis).
- Processed GTFS scheduled service and stop locations for 2027; original feed provenance should be checked against the locally retained GTFS source archive before attribution to a particular provider.
The final score can be reconstructed with [Script 21](scripts/21_final_randstad_living_index.R) using the two published processed input files at these paths:
- [16_all_indicators_and_ranks.csv](outputs/scoreboard/16_all_indicators_and_ranks.csv)
- [19_final_transit_ranking.csv](outputs/transit_final/19_final_transit_ranking.csv)
From the repository root, run source("scripts/21_final_randstad_living_index.R") in R with ggplot2 installed. Reproducing all upstream data preparation and mapping additionally requires the original CBS/GTFS extracts, geospatial project files and upstream R/QGIS processing steps, which are not all included in this repository.

See [SOURCES.md](SOURCES.md) for data provenance and [METHODOLOGY.md](METHODOLOGY.md) for aggregation, validation, and limitations.
Interpretation and limitations
- Resident-centered geography: CBS neighborhood access measures are averaged using population weights. Zero-population areas, including many industrial/port neighborhoods, are not treated as equally important as populated areas. Municipality boundary sizes still differ.
- Walkability proxy: CBS road-network proximity does not directly measure pedestrian comfort, intersection design, crossing safety, or actual walking-trip travel time.
- Housing proxy: The price-to-income ratio compares prices of homes sold with median local disposable incomes; it does not measure rental costs, mortgages, or the price of a comparable-quality dwelling.
- Public transport proxy: Stop access is estimated using straight-line distances from neighborhood representative points to stops with at least four scheduled departures per hour. Stop-level departure counts are not unique vehicle trips or passenger capacity.
- Social/cultural and family services: Proximity to the nearest venue says little about quality, choice, opening hours, vacancies or admission.
- Different reference periods: CBS access and housing figures use 2024 data; transit uses 2027 schedules. The secondary-school proximity indicator's underlying source vintage should be verified in CBS metadata.
- Not an environmental index: Air pollution, greenery, carbon emissions and other sustainability outcomes are not scored in this version. Better access to non-car travel is not itself proof of lower emissions.
Purpose
This independent portfolio exercise applies spatial analysis, statistical comparison, reproducible scoring, and data visualization to urban geography. It is designed to make trade-offs visible, not to declare a universal “best” city for every person.
