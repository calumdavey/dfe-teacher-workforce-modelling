# 01_build_cold_spot_classifier.R
# Build a school-level cold-spot classifier:
#   each open state-funded mainstream school in England
#   -> LSOA -> IMD 2019 decile (and IDACI decile) -> cold-spot flag
#
# Output: data/processed/schools_with_imd.csv
#         outputs/cold_spot_summary.csv

library(tidyverse)

# -- Paths ---------------------------------------------------------------------
proj <- "/Users/calumdavey/Documents/Claude/DfE Teacher Workforce Modelling"
raw  <- file.path(proj, "data/raw")
proc <- file.path(proj, "data/processed")
out  <- file.path(proj, "outputs")

dir.create(proc, showWarnings = FALSE, recursive = TRUE)
dir.create(out,  showWarnings = FALSE, recursive = TRUE)

# -- 1. Load GIAS --------------------------------------------------------------
# The GIAS extract uses Windows-1252 encoding. Read as characters first so
# URN/LSOA codes keep their leading structure.
gias_path <- list.files(raw, pattern = "^gias_.*\\.csv$", full.names = TRUE) |>
  sort() |> tail(1)

message("Loading GIAS from: ", basename(gias_path))

gias <- read_csv(
  gias_path,
  locale      = locale(encoding = "Windows-1252"),
  show_col_types = FALSE,
  guess_max   = 50000
)

# Narrow to the fields we need
gias_slim <- gias |>
  transmute(
    urn                = as.integer(URN),
    la_code            = `LA (code)`,
    la_name            = `LA (name)`,
    establishment_name = EstablishmentName,
    type_group         = `EstablishmentTypeGroup (name)`,
    phase              = `PhaseOfEducation (name)`,
    status             = `EstablishmentStatus (name)`,
    n_pupils           = suppressWarnings(as.numeric(NumberOfPupils)),
    pct_fsm            = suppressWarnings(as.numeric(PercentageFSM)),
    region             = `GOR (name)`,
    district           = `DistrictAdministrative (name)`,
    lsoa_code          = `LSOA (code)`,
    lsoa_name          = `LSOA (name)`,
    postcode           = Postcode
  )

# Filter to open state-funded mainstream schools in England, primary & secondary
# Type groups in GIAS include: "Academies", "Local authority maintained schools",
# "Free Schools", "Colleges", "Independent schools", "Other types", "Special schools"
state_mainstream_groups <- c(
  "Academies",
  "Local authority maintained schools",
  "Free Schools"
)

mainstream_phases <- c("Primary", "Secondary", "Middle deemed primary",
                       "Middle deemed secondary", "All-through")

schools <- gias_slim |>
  filter(
    status == "Open",
    type_group %in% state_mainstream_groups,
    phase %in% mainstream_phases,
    !is.na(lsoa_code),
    str_starts(lsoa_code, "E")   # England LSOAs start "E01..."
  )

message("Open state-funded mainstream schools (England): ", nrow(schools))

# -- 2. Load IMD 2019 ----------------------------------------------------------
imd_raw <- read_csv(
  file.path(raw, "imd2019_all_scores.csv"),
  show_col_types = FALSE
)

# Column names have line breaks inserted -- clean them up
names(imd_raw) <- names(imd_raw) |>
  str_replace_all("\n", " ") |>
  str_squish()

imd <- imd_raw |>
  transmute(
    lsoa_code        = `LSOA code (2011)`,
    imd_score        = `Index of Multiple Deprivation (IMD) Score`,
    imd_rank         = `Index of Multiple Deprivation (IMD) Rank (where 1 is most deprived)`,
    imd_decile       = `Index of Multiple Deprivation (IMD) Decile (where 1 is most deprived 10% of LSOAs)`,
    idaci_score      = `Income Deprivation Affecting Children Index (IDACI) Score (rate)`,
    idaci_decile     = `Income Deprivation Affecting Children Index (IDACI) Decile (where 1 is most deprived 10% of LSOAs)`
  )

message("IMD LSOAs: ", nrow(imd))

# -- 3. Join -------------------------------------------------------------------
schools_imd <- schools |>
  left_join(imd, by = "lsoa_code")

n_missing <- sum(is.na(schools_imd$imd_decile))
message("Schools with no IMD match: ", n_missing,
        " (expected 0 if LSOAs are 2011 and GIAS is up to date)")

# Cold-spot flag: IMD decile 1-2 (most deprived 20%)
schools_imd <- schools_imd |>
  mutate(
    cold_spot        = imd_decile <= 2,
    cold_spot_idaci  = idaci_decile <= 2
  )

write_csv(schools_imd, file.path(proc, "schools_with_imd.csv"))
message("Wrote: ", file.path(proc, "schools_with_imd.csv"))

# -- 4. Descriptive summary ---------------------------------------------------
summary_by_decile <- schools_imd |>
  filter(!is.na(imd_decile)) |>
  group_by(phase, imd_decile) |>
  summarise(
    n_schools = n(),
    n_pupils  = sum(n_pupils, na.rm = TRUE),
    mean_fsm  = mean(pct_fsm, na.rm = TRUE),
    .groups = "drop"
  )

write_csv(summary_by_decile, file.path(out, "cold_spot_summary_by_decile.csv"))

summary_by_la <- schools_imd |>
  filter(!is.na(imd_decile)) |>
  group_by(la_code, la_name, region) |>
  summarise(
    n_schools       = n(),
    n_cold_spot     = sum(cold_spot, na.rm = TRUE),
    pct_cold_spot   = mean(cold_spot, na.rm = TRUE) * 100,
    n_pupils        = sum(n_pupils, na.rm = TRUE),
    n_pupils_cold   = sum(n_pupils[cold_spot], na.rm = TRUE),
    .groups = "drop"
  ) |>
  arrange(desc(pct_cold_spot))

write_csv(summary_by_la, file.path(out, "cold_spot_summary_by_la.csv"))

message("Wrote outputs to: ", out)

cat("\n--- HEADLINE NUMBERS ---\n")
cat("Total schools:       ", nrow(schools_imd), "\n")
cat("Cold-spot schools:   ", sum(schools_imd$cold_spot, na.rm = TRUE),
    " (", round(mean(schools_imd$cold_spot, na.rm = TRUE) * 100, 1), "%)\n", sep = "")
cat("Top 10 LAs by cold-spot share:\n")
print(head(summary_by_la, 10))
