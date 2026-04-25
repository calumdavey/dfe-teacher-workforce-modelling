# DfE Teacher Workforce Modelling — NIoT briefing

> **Note.** This is a personal piece of analysis. It does not represent
> the position of the National Institute of Teaching or any other
> organisation. All views, errors and interpretations are my own.

A short analysis of the 2026/27 DfE PGITT trainee need cuts and the
2024/25 School Workforce Census, looking at supply through a deprivation
lens.

**Briefing (HTML):** [`docs/index.html`](docs/index.html) — once GitHub
Pages is enabled, this will be served at the repo's Pages URL.

## Repo structure

```
.
├── research_plan.md                  Project plan
├── scripts/
│   ├── 01_build_cold_spot_classifier.R
│   ├── 02_pgitt_year_on_year.R
│   └── 03_swc_need_indicators.R
├── outputs/                          Tidy CSVs and PNG charts
└── docs/
    ├── index.Rmd                     Briefing source
    └── index.html                    Rendered briefing
```

`data/raw/` and `data/processed/` are gitignored. Re-create them by
downloading the source files (URLs below) and running the scripts in
order.

## Data sources

| File | Source |
|---|---|
| `dfe_pgitt_2026-27.zip` | [DfE EES — Teacher demand and PGITT need 2026-27](https://explore-education-statistics.service.gov.uk/find-statistics/teacher-demand-and-postgraduate-trainee-need/2026-27) |
| `swc_2024.zip` | [DfE EES — School Workforce in England 2024](https://explore-education-statistics.service.gov.uk/find-statistics/school-workforce-in-england/2024) |
| `gias_<date>.csv` | [Get Information About Schools — daily extract](https://get-information-schools.service.gov.uk/Downloads) |
| `imd2019_all_scores.csv` | [MHCLG — English Indices of Deprivation 2019, File 7](https://www.gov.uk/government/statistics/english-indices-of-deprivation-2019) |

Place all four under `data/raw/`. Unzip the two ZIPs into
`data/raw/dfe_pgitt_2026-27/` and `data/raw/swc_2024/` respectively.

## Re-running the analysis

```r
source("scripts/01_build_cold_spot_classifier.R")
source("scripts/02_pgitt_year_on_year.R")
source("scripts/03_swc_need_indicators.R")
rmarkdown::render("docs/index.Rmd", output_file = "index.html")
```

Requires R with `tidyverse`, `scales`, `rmarkdown`, `knitr`.
