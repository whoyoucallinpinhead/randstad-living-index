
# Data Sources — Randstad Living Index

This document records the datasets used in the Randstad Living Index, their provenance, and their role in the analysis.

The project prioritizes official Dutch government data where available, supplemented by other sources for transportation networks, service locations, and amenities.

## Source inventory

| Source | Dataset or information | Role in project |
|---|---|---|
| Statistics Netherlands (CBS) | Neighborhood and municipal statistics, including population, housing, and household characteristics | Demographic and socioeconomic comparisons |
| CBS geographic boundaries | Municipal and neighborhood geometries | Spatial analysis and mapping |
| Public transport timetable data | Stop locations and scheduled services | Transit proximity and service-frequency analysis |
| Geographic points of interest | Locations of amenities and services | Accessibility and liveliness comparisons |

**Verification status:** This is a preliminary source inventory. Exact dataset titles, provider names, URLs, extraction dates, versions, and licensing terms will be added after checking the underlying project files.

## Data provenance principles

- Prioritize authoritative and publicly documented sources.
- Record the reference year and retrieval date of each dataset.
- Distinguish official statistics from third-party geographic information.
- Document any spatial or statistical transformations.
- Avoid redistributing restricted datasets without permission.
- Identify missing data and incompatible geographic or temporal coverage.

## Reproducibility

The project uses QGIS and R. A reproducible release should identify the scripts, input datasets, transformations, and software dependencies necessary to recreate each published output.

Where original datasets cannot be redistributed, this document will provide links to the providers and instructions for retrieving them.
