# 03_swc_need_indicators.R
# Pull "need" indicators from the School Workforce Census 2024
# at school level, then summarise:
#   1. National picture for 2024/25
#   2. By IMD decile (joining to schools_with_imd from script 01)
#
# Need indicators used:
#   - vacancy rate (per 1,000 teachers)
#   - temporarily-filled rate
#   - turnover (% of teachers leaving the state-funded system)
#   - pupil-to-qualified-teacher ratio
#   - subject specialism (national only — kept for context)

library(tidyverse)
library(scales)

proj <- "/Users/calumdavey/Documents/Claude/DfE Teacher Workforce Modelling"
swc  <- file.path(proj, "data/raw/swc_2024/data")
proc <- file.path(proj, "data/processed")
out  <- file.path(proj, "outputs")

# -- 1. Load school-level files for 2024/25 ------------------------------------
year_filter <- 202425  # 2024/25 academic year

vacancies <- read_csv(
  file.path(swc, "vacancies_number_rate_sch_2010_2024.csv"),
  show_col_types = FALSE
) |>
  filter(time_period == year_filter, geographic_level == "School") |>
  transmute(
    urn       = as.integer(school_urn),
    school_type,
    vacancy   = as.numeric(vacancy),
    vac_rate  = as.numeric(rate),
    tempfilled = as.numeric(tempfilled),
    temprate  = as.numeric(temprate)
  )

message("Vacancies rows: ", nrow(vacancies))

turnover <- read_csv(
  file.path(swc, "teacher_turnover_2010_2024_sch.csv"),
  show_col_types = FALSE
) |>
  filter(time_period == 202324) |>   # turnover file lags one year
  transmute(
    urn       = as.integer(school_urn),
    fte_in_year = as.numeric(teacher_fte_in_census_year),
    pct_remained = as.numeric(remained_in_the_same_school),
    pct_left_system = as.numeric(`left_the_state-funded_system`),
    pct_left_to_other_school = as.numeric(`left_to_another_state-funded_school`)
  )

message("Turnover rows: ", nrow(turnover))

ptr <- read_csv(
  file.path(swc, "workforce_ptrs_2010_2024_sch.csv"),
  show_col_types = FALSE
) |>
  filter(time_period == year_filter, geographic_level == "School") |>
  transmute(
    urn = as.integer(school_urn),
    pupils_fte = as.numeric(pupils_fte),
    qual_teachers_fte = as.numeric(qualified_teachers_fte),
    teachers_fte = as.numeric(teachers_fte),
    ptr_qualified = as.numeric(pupil_to_qual_teacher_ratio),
    ptr_all       = as.numeric(pupil_to_qual_unqual_teacher_ratio)
  )

message("PTR rows: ", nrow(ptr))

# -- 2. Combine school-level workforce data ------------------------------------
school_workforce <- vacancies |>
  left_join(turnover, by = "urn") |>
  left_join(ptr,      by = "urn")

# -- 3. National headline (all schools in the SWC for 2024/25) -----------------
national <- read_csv(
  file.path(swc, "vacancies_number_rate_nat_reg_la_2010_2024.csv"),
  show_col_types = FALSE
) |>
  filter(time_period == year_filter, geographic_level == "National")

cat("\n--- NATIONAL HEADLINE (2024/25) ---\n")
print(national |> select(any_of(c("country_name", "vacancy", "rate",
                                  "tempfilled", "temprate"))))

# -- 4. Subject-level vacancies (national) -------------------------------------
subj_vac <- read_csv(
  file.path(swc, "vacancies_secondary_classroom_teachers_subjects_nat_2010_2024.csv"),
  show_col_types = FALSE
) |>
  filter(time_period == year_filter)

cat("\n--- SECONDARY VACANCIES BY SUBJECT, 2024/25 (national) ---\n")
print(subj_vac |>
        select(vacancy_subject, vacancies, vacancy_rate) |>
        arrange(desc(vacancy_rate)))

write_csv(subj_vac, file.path(out, "swc_subject_vacancies_2024.csv"))

# -- 5. Join to cold-spot classifier -------------------------------------------
classifier_path <- file.path(proc, "schools_with_imd.csv")
if (!file.exists(classifier_path)) {
  stop("Run scripts/01_build_cold_spot_classifier.R first.")
}

schools <- read_csv(classifier_path, show_col_types = FALSE)

joined <- schools |>
  inner_join(school_workforce, by = "urn")

message("Schools with workforce data after join: ", nrow(joined))

# -- 6. Cold-spot vs rest ------------------------------------------------------
# Treat IMD decile 1-2 = cold spot, 9-10 = least deprived for comparison
joined <- joined |>
  mutate(decile_group = case_when(
    imd_decile %in% 1:2  ~ "Decile 1-2 (most deprived)",
    imd_decile %in% 3:4  ~ "Decile 3-4",
    imd_decile %in% 5:6  ~ "Decile 5-6",
    imd_decile %in% 7:8  ~ "Decile 7-8",
    imd_decile %in% 9:10 ~ "Decile 9-10 (least deprived)",
    TRUE                 ~ NA_character_
  ))

# Winsorise extreme rates to dampen distorting outliers (rates > 100 per 1000)
joined <- joined |>
  mutate(
    vac_rate  = pmin(vac_rate, 200, na.rm = FALSE),
    temprate  = pmin(temprate, 200, na.rm = FALSE)
  )

# Phase-stratified summary
need_summary <- joined |>
  filter(!is.na(decile_group),
         phase %in% c("Primary", "Secondary")) |>
  group_by(phase, decile_group) |>
  summarise(
    n_schools           = n(),
    pct_with_vacancy    = mean(vacancy > 0, na.rm = TRUE) * 100,
    mean_vacancy_rate   = mean(vac_rate, na.rm = TRUE),
    median_vacancy_rate = median(vac_rate, na.rm = TRUE),
    pct_with_tempfilled = mean(tempfilled > 0, na.rm = TRUE) * 100,
    mean_temprate       = mean(temprate, na.rm = TRUE),
    mean_pct_left_system = mean(pct_left_system, na.rm = TRUE),
    mean_ptr_qualified   = mean(ptr_qualified, na.rm = TRUE),
    .groups = "drop"
  )

write_csv(need_summary, file.path(out, "need_by_decile.csv"))

cat("\n--- NEED INDICATORS BY IMD DECILE (2024/25) ---\n")
print(need_summary, n = Inf)

# -- 7. Cold-spot vs least-deprived: ratio table -------------------------------
cs_vs_ld <- need_summary |>
  filter(decile_group %in% c("Decile 1-2 (most deprived)",
                              "Decile 9-10 (least deprived)")) |>
  pivot_longer(cols = -c(phase, decile_group)) |>
  pivot_wider(names_from = decile_group, values_from = value) |>
  mutate(
    cs_vs_ld_ratio = `Decile 1-2 (most deprived)` /
                     `Decile 9-10 (least deprived)`
  ) |>
  rename(metric = name) |>
  arrange(phase, metric)

write_csv(cs_vs_ld, file.path(out, "need_cold_vs_least.csv"))

cat("\n--- COLD SPOT vs LEAST DEPRIVED (ratio > 1 = greater 'need' in cold spots) ---\n")
print(cs_vs_ld, n = Inf)

# -- 8. Charts -----------------------------------------------------------------
p1 <- need_summary |>
  ggplot(aes(decile_group, mean_vacancy_rate, fill = phase)) +
  geom_col(position = "dodge") +
  scale_fill_brewer(palette = "Set2") +
  labs(
    title    = "Mean vacancy rate by IMD decile of school location, 2024/25",
    subtitle = "Vacancy rate per 1,000 teachers in service. Source: DfE SWC.",
    x = NULL, y = "Mean vacancy rate", fill = "Phase"
  ) +
  theme_minimal(base_size = 11) +
  theme(axis.text.x = element_text(angle = 25, hjust = 1))

ggsave(file.path(out, "fig_need_vacancy_by_decile.png"),
       p1, width = 9, height = 5, dpi = 200)

p2 <- need_summary |>
  ggplot(aes(decile_group, mean_pct_left_system, fill = phase)) +
  geom_col(position = "dodge") +
  scale_fill_brewer(palette = "Set2") +
  labs(
    title    = "Mean % of teachers leaving the state-funded system, 2023/24 -> 2024/25",
    subtitle = "By IMD decile of school location. Source: DfE SWC.",
    x = NULL, y = "% leaving system", fill = "Phase"
  ) +
  theme_minimal(base_size = 11) +
  theme(axis.text.x = element_text(angle = 25, hjust = 1))

ggsave(file.path(out, "fig_need_leavers_by_decile.png"),
       p2, width = 9, height = 5, dpi = 200)

message("\nWrote charts to: ", out)
