
# Methodology — Randstad Living Index

## 1. Research design

The Randstad Living Index is an exploratory GIS and quantitative comparison of urban living conditions in five selected Dutch municipalities.

The project asks:

> Which municipality performs best across five personally prioritized dimensions of urban living, and how do the spatial conditions behind these results vary across neighborhoods?

The index distinguishes between two elements:

1. **Empirical measurements**, obtained from geographic and statistical datasets.
2. **Analytical preferences**, which determine indicator selection, category weighting, and the final ranking procedure.

The resulting index is reproducible and transparent, but it is not value-neutral or universally applicable.

## 2. Geographic scope

Five municipalities participate in the final ranking:

- Delft (GM0503)
- Den Haag (GM0518)
- Leiden (GM0546)
- Rotterdam (GM0599)
- Utrecht (GM0344)

Amsterdam (GM0363) is included for comparison but does not receive category positions or an overall rank.

Municipalities are evaluated using their complete official boundaries, not just historic centers, dense urban districts, or areas close to major railway stations.

Neighborhood-level analysis uses CBS *buurten*.

The spatial data are processed in **Amersfoort / RD New (EPSG:28992)** where appropriate.

### Population weighting

For suitable accessibility indicators, municipal estimates are calculated using neighborhood residential population:

\[
D_c = \frac{\sum_b P_b D_b}{\sum_b P_b}
\]

Where:

- \(D_c\) = estimated accessibility distance for municipality \(c\).
- \(P_b\) = recorded residential population of neighborhood \(b\).
- \(D_b\) = reported accessibility distance for neighborhood \(b\).

Only neighborhoods with valid, positive populations and valid nonnegative distances are included.

This is important for municipalities such as Rotterdam, whose boundaries contain extensive industrial and port areas.

Uninhabited neighborhoods contribute no weight to population-weighted municipal accessibility estimates. Sparsely populated neighborhoods contribute in proportion to their residents, not their land area.

The calculation is not restricted to the municipality's inner city. It represents a municipal resident-weighted average.

Population-weighted aggregation does not eliminate ecological bias or reveal accessibility for every individual household.

## 3. Data quality and validation

The primary accessibility analysis uses the CBS Wijk- en Buurtkaart 2024 version 3 and its associated municipal and neighborhood attributes.

The processed study dataset contains 978 neighborhoods across six municipalities, including the Amsterdam benchmark.

The original R workflow:

- Identifies six municipalities using official municipality codes.
- Excludes invalid, suppressed, or nonpositive population observations.
- Excludes unavailable or negative accessibility measurements.
- Computes residential population-weighted municipal estimates.
- Checks valid population coverage.
- Compares estimated municipal values against reported CBS municipal values.

The recorded municipal estimates agree closely with published municipal distances, generally within the precision of values reported to one decimal kilometer.

A minimum of 90% valid population coverage is required for scoring. The completed accessibility datasets report coverage above 99.98% in the six-city comparison.

These checks establish internal consistency and close agreement with the saved official figures. They do not constitute a complete independent audit of every upstream source observation.

## 4. The five categories

Each category contributes **20%** to the overall index.

| Category | Weight | Indicators |
|---|---:|---|
| Walkable Access | 20% | Four everyday-destination proximity measures |
| Housing Affordability | 20% | One home price-to-income ratio |
| Public Transportation | 20% | Frequent-stop access, service intensity, and off-peak availability |
| Social & Cultural Access | 20% | Six amenity proximity measures |
| Family Services | 20% | Childcare, primary schools, and secondary schools |

The five parent categories are weighted equally.

Individual indicators are ranked separately before aggregation. For the transit category, the three established subdimensions use their documented weights from the GTFS analysis.

### 4.1 Walkable Access

Four CBS residential accessibility indicators are used:

1. Distance to the nearest large supermarket.
2. Distance to the nearest other daily-goods shop.
3. Distance to the nearest GP practice.
4. Distance to the nearest pharmacy.

Each indicator contributes equally to the category's mean indicator rank.

Lower distance is preferable.

CBS proximity measurements describe travel distance over its underlying road network. They are **not measurements of actual pedestrian routes** or of the pedestrian experience.

The category is therefore labeled **Walkable Access** rather than a comprehensive walkability score.

It does not independently measure sidewalks, traffic safety, street connectivity, crossing quality, cycling facilities, or perceived walkability.

### 4.2 Housing Affordability

The housing indicator compares:

- Mean transaction price of existing homes sold in 2024.
- Median annual disposable household income in 2024.

The ratio is:

\[
H_c =
\frac{\text{Mean sold-home price}_c}
{\text{Median annual disposable household income}_c}
\]

Lower ratios receive better category positions.

The underlying CBS price measure comes from table 83625NED. The income measure comes from table 86380NED, using private households excluding student households and the table's 2026 municipality classification.

Income values reported in thousands of euros are converted to euros before the ratio is calculated.

This is a descriptive purchase-price-to-local-income comparison, not a complete housing affordability assessment.

It does not account for:

- Mortgage rates or lending restrictions.
- Household savings or wealth.
- Housing size and quality.
- Rental housing affordability.
- Differences in the mix of homes sold.
- Income earned elsewhere in the regional labor market.

### 4.3 Public Transportation

The transit category uses processed GTFS stop-level timetable information for 2027 and 2024 CBS municipal and neighborhood population geography.

Three time periods are represented:

- Weekday morning.
- Weekday evening.
- Saturday midday.

The analysis includes scheduled bus, tram/light-rail, metro, and rail service represented in the processed GTFS feed.

The three transit dimensions are:

| Dimension | Internal weight |
|---|---:|
| Frequent-stop accessibility | 40% |
| Scheduled service intensity per resident | 40% |
| Evening/weekend frequent-stop availability | 20% |

These weights determine the transit category ranking. The completed category then contributes 20% to the overall Living Index.

**Frequent-stop accessibility**

A stop is treated as frequent when it has at least four scheduled departures per hour in the relevant period.

For each populated neighborhood, an internal representative point is constructed.

The method estimates the share of neighborhood residents assigned to a point within 500 meters straight-line distance of a qualifying stop.

All regional stops are eligible, including stops immediately outside a municipality boundary.

This is a neighborhood-point approximation, **not** an exact percentage of households within a 500-meter walking route.

**Service intensity**

Scheduled departures per hour at stops within each municipality are summed and divided by the municipality's resident population, expressed per 1,000 residents.

This avoids directly ranking cities by their absolute stop or departure counts.

However, a vehicle contributes a departure at each stop along its route. These measurements therefore represent stop-level service supply, not distinct vehicle journeys or transport capacity.

**Off-peak availability**

Evening and Saturday frequent-stop accessibility are averaged to evaluate service availability outside weekday morning commuting conditions.

This overlaps conceptually with the accessibility dimension, which also includes evening and Saturday values. Alternative-weight calculations were therefore examined in the transit analysis.

**Transit ranking**

The five municipalities are ranked on each of the three dimensions.

Their weighted transit ranks are combined using the 40/40/20 scheme.

The resulting transit positions are incorporated into the final index.

The method does not directly measure door-to-door travel time, transfers, service reliability, crowding, ticket prices, or the number of useful destinations reachable.

### 4.4 Social & Cultural Access

Six CBS accessibility indicators are included:

1. Cafés.
2. Restaurants.
3. Libraries.
4. Museums.
5. Cinemas.
6. Performing-arts venues.

Each indicator contributes equally to the category's mean indicator rank.

Lower population-weighted residential distance is preferred.

This category does **not** claim to measure a city's complete social or cultural vitality.

In particular, it does not directly measure:

- Venue quality or popularity.
- Number of alternative venues within reach.
- Late-night opening hours.
- Frequency or diversity of cultural events.
- Social interaction or community participation.
- Prices or admission fees.

For this reason, **Social & Cultural Access** is more accurate than the broader term *Liveliness*.

### 4.5 Family Services

Three CBS residential accessibility indicators are used:

1. Childcare facilities.
2. Primary schools.
3. Secondary schools.

Each indicator contributes equally to the category's mean indicator rank.

Lower distance is preferred.

These are resident-weighted proximity statistics, not measurements restricted to households with children.

The category does not measure service quality, available childcare places, school admissions, educational outcomes, teaching language, or actual family-specific demand.

School-related figures must also be interpreted with their official reference-year and school-year definitions.

## 5. Ranking and aggregation

### 5.1 Indicator ranks

Within the five scored municipalities, every selected indicator is ranked from 1 to 5.

For distance-based indicators, lower values are better.

For the housing price-to-income ratio, lower values are better.

For the transit dimensions, higher service or coverage values are better.

The Amsterdam benchmark is excluded before calculating these positions.

### 5.2 Category ranks

Within the three multi-indicator CBS accessibility categories, the mean of the individual indicator ranks is calculated.

Cities are then ordered by this mean.

A lower mean indicator rank corresponds to a better category position.

If two municipalities have the same mean indicator rank, the lower unrounded mean raw amenity distance is used as the secondary tiebreaker.

The final alphabetical order is used only if both numerical measures remain tied.

These tiebreakers are transparent ordering conventions. They do not imply that very small distance differences are substantively important.

Housing uses its single ratio directly.

Public transportation uses the completed weighted transit ranking.

Every municipality consequently receives one whole-number position, 1 through 5, in each of the five parent categories.

### 5.3 Overall ranking

The overall composite value is the arithmetic mean of the five category positions:

\[
R_c =
\frac{
r_{c,1} + r_{c,2} + r_{c,3} +
r_{c,4} + r_{c,5}
}{5}
\]

Where \(r_{c,k}\) is municipality \(c\)'s position in category \(k\).

**The lowest mean category rank wins.**

Overall ties are resolved in this order:

1. Most first-place category finishes.
2. Most second-place category finishes.
3. Most third-place category finishes.
4. Alphabetical order, if still tied.

Utrecht and Leiden both have a mean category rank of 4.00. Utrecht finishes fourth because it has a second-place category result, while Leiden has none.

### 5.4 Why relative ranks are used

The project originally explored min-max normalized scores.

Those scores were not retained because they could exaggerate minor differences, assigning zero to the lowest-ranked city even when its absolute accessibility was relatively good.

The final framework uses straightforward comparative ranks instead.

A category position of 5 therefore does not indicate objectively poor quality. It indicates the weakest performance within this particular five-city group and defined indicator set.

No separate absolute score out of 10 is claimed.

This approach improves interpretability but also loses information about the magnitude of the differences. Raw indicator measurements are retained to address that limitation.

## 6. Sensitivity analysis

The final analysis uses six weighting scenarios:

- Baseline: five categories weighted 20% each.
- Walkable Access emphasis: 40% for Walkable Access, 15% each for the others.
- Housing Affordability emphasis: 40% for housing, 15% each for the others.
- Public Transportation emphasis: 40% for transit, 15% each for the others.
- Social & Cultural Access emphasis: 40% for social/cultural access, 15% each for the others.
- Family Services emphasis: 40% for family services, 15% each for the others.

The full overall ranking is recalculated for each scenario.

The minimum and maximum resulting position for each municipality are reported in the outputs.

This is a limited deterministic sensitivity test, not a statistical confidence interval or proof that the results are independent of methodological choices.

Transit also has a separate internal weighting sensitivity analysis.

## 7. Supporting spatial analyses

The five published QGIS maps examine neighborhood-level patterns that are not always visible in city averages.

They include:

- Transit access and proximity gaps.
- Overlapping GP and transit accessibility disadvantages.
- Housing value and income mismatches.
- Family household presence relative to housing values.
- Social and cultural venue concentration.

The original R figures provide direct comparisons of municipal measurements.

These visualizations support the research interpretation without being treated as separate additional category weights.

A municipality can have a strong average score while containing neighborhoods with poor access to particular services.

## 8. Data sources and reference years

Primary sources include:

- CBS Wijk- en Buurtkaart 2024 version 3.
- CBS 2024 proximity indicators.
- CBS StatLine table 83625NED for sold-home prices.
- CBS StatLine table 86380NED for household income.
- Processed GTFS timetable and stop-frequency data for 2027.

The index combines different reference years.

In particular, transit describes the analyzed 2027 timetable periods, whereas its demographic denominators and the principal CBS accessibility indicators are based on 2024 data.

These are not simultaneous observations.

See [SOURCES.md](SOURCES.md) for source links, processing details, and reproducibility notes.

## 9. Main limitations

**Comparative scope:** Only five selected municipalities are ranked. Results cannot automatically be generalized to other Dutch cities.

**Subjectivity:** The categories, indicator choices, tiebreakers, and equal parent-category weights are analytical decisions.

**Spatial aggregation:** Population-weighted municipal averages conceal inequalities between neighborhoods and residents.

**Proximity versus experience:** Being near an amenity does not imply convenient, affordable, high-quality, or personally suitable access.

**Housing:** The selected ratio does not measure all forms of affordability.

**Transit:** Scheduled service is a supply measure and does not establish reliability or useful journey opportunities.

**Temporal consistency:** Reference years and source vintages differ.

**Indicator completeness:** Street design, employment opportunities, perceived safety, rental prices, venue choice, and environmental quality are not fully represented in the scored categories.

**Ecological interpretation:** Area-level relationships do not establish outcomes for particular individuals.

**Causal interpretation:** Descriptive spatial comparisons do not demonstrate causal relationships.

## 10. Sustainability and exclusions

Environmental sustainability is not a separate scored category in the finalized framework.

The project is relevant to sustainable urbanism through its emphasis on local accessibility, services, and public transportation.

However, it does not directly quantify air pollution, greenhouse gas emissions, urban vegetation, biodiversity, or resource consumption.

Other excluded or context-only measures include:

- Parks and green-space access.
- Rental affordability.
- Late-night venue opening hours.
- Meetup participation.
- Public transport fares.
- Crime and perceived safety.
- Employment opportunities.
- International rail and airport connectivity.

These exclusions reflect data availability, methodological comparability, and the project's deliberately bounded scope.

They should not be interpreted as evidence that the excluded conditions are unimportant.

## 11. Reproducibility

The final five-category ranking is generated by:

[`scripts/21_final_randstad_living_index.R`](scripts/21_final_randstad_living_index.R)

The script reads the existing derived accessibility, housing, family-services, and transit results.

It then:

1. Validates the inputs.
2. Reconstructs indicator ranks.
3. Calculates whole-number category positions.
4. Applies the equal-weight overall method.
5. Records category tiebreakers.
6. Tests alternative category weights.
7. Exports final CSV tables and PNG/PDF graphics.

The final ranking calculation is reproducible from its published derived inputs.

Recreating all upstream spatial and GTFS datasets requires the original geographic data and timetable-processing workflows.

This project is intended as a transparent, critical GIS and quantitative research exercise rather than an official livability classification.
