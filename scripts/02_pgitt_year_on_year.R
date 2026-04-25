# 02_pgitt_year_on_year.R
# Compare PGITT trainee need across years 2021/22 -> 2026/27,
# by subject and phase. Outputs a wide table and two charts.
#
# Note: DfE re-cast prior-year "targets" as "need" in this timeseries, so the
# series is directly comparable across the policy framing change.

library(tidyverse)
library(scales)

proj <- "/Users/calumdavey/Documents/Claude/DfE Teacher Workforce Modelling"
raw  <- file.path(proj, "data/raw/dfe_pgitt_2026-27/data")
out  <- file.path(proj, "outputs")

dir.create(out, showWarnings = FALSE, recursive = TRUE)

# -- 1. Load -------------------------------------------------------------------
pgitt <- read_csv(
  file.path(raw, "pgitt_need_202627_timeseries.csv"),
  show_col_types = FALSE
)

# Tidy
pgitt <- pgitt |>
  transmute(
    year     = paste0(substr(time_period, 1, 4), "/", substr(time_period, 5, 6)),
    subject,
    phase    = education_phase,
    need     = as.integer(pgitt_trainee_need_count)
  )

# -- 2. Wide table: subject x year ---------------------------------------------
wide <- pgitt |>
  pivot_wider(
    id_cols     = c(phase, subject),
    names_from  = year,
    values_from = need
  )

# Add absolute and % change vs each previous year
year_cols <- sort(unique(pgitt$year))
last_year <- tail(year_cols, 1)        # "2026/27"
prev_year <- tail(year_cols, 2)[1]     # "2025/26"
first_yr  <- head(year_cols, 1)        # "2021/22"

wide <- wide |>
  mutate(
    chg_vs_prev_n   = .data[[last_year]] - .data[[prev_year]],
    chg_vs_prev_pct = round((.data[[last_year]] - .data[[prev_year]]) /
                              .data[[prev_year]] * 100, 1),
    chg_vs_2122_n   = .data[[last_year]] - .data[[first_yr]],
    chg_vs_2122_pct = round((.data[[last_year]] - .data[[first_yr]]) /
                              .data[[first_yr]] * 100, 1)
  ) |>
  arrange(phase, desc(.data[[last_year]]))

write_csv(wide, file.path(out, "pgitt_subject_year_table.csv"))
message("Wrote: ", file.path(out, "pgitt_subject_year_table.csv"))

# -- 3. Headline summary --------------------------------------------------------
totals <- pgitt |>
  filter(subject == "Total") |>
  arrange(phase, year)

cat("\n--- TOTAL PGITT NEED, by phase and year ---\n")
print(totals |> pivot_wider(names_from = year, values_from = need))

# -- 4. Subject-level: biggest movers -------------------------------------------
secondary <- wide |>
  filter(phase == "Secondary", subject != "Total") |>
  arrange(chg_vs_prev_pct)

cat("\n--- SECONDARY: biggest year-on-year falls (2025/26 -> 2026/27) ---\n")
print(secondary |>
        select(subject, !!prev_year, !!last_year, chg_vs_prev_n, chg_vs_prev_pct) |>
        head(10))

cat("\n--- SECONDARY: biggest year-on-year rises (2025/26 -> 2026/27) ---\n")
print(secondary |>
        select(subject, !!prev_year, !!last_year, chg_vs_prev_n, chg_vs_prev_pct) |>
        tail(10) |> arrange(desc(chg_vs_prev_pct)))

# -- 5. Charts -----------------------------------------------------------------

# 5a. Total by phase, time series
p_totals <- totals |>
  filter(phase != "Total") |>
  ggplot(aes(year, need, group = phase, colour = phase)) +
  geom_line(linewidth = 1) +
  geom_point(size = 2) +
  scale_y_continuous(labels = comma) +
  labs(
    title    = "PGITT trainee need, England, by phase",
    subtitle = "Source: DfE Teacher demand and PGITT need 2026-27",
    x = NULL, y = "Trainees needed", colour = "Phase"
  ) +
  theme_minimal(base_size = 12)

ggsave(file.path(out, "fig_pgitt_total_by_phase.png"),
       p_totals, width = 8, height = 5, dpi = 200)

# 5b. Secondary subjects, ordered by 2026/27 size, with delta annotation
sec_long <- pgitt |>
  filter(phase == "Secondary", subject != "Total")

# Order subjects by 2026/27 need (largest first)
order_subjects <- sec_long |>
  filter(year == last_year) |>
  arrange(desc(need)) |>
  pull(subject)

sec_long <- sec_long |>
  mutate(subject = factor(subject, levels = order_subjects))

p_sec <- sec_long |>
  ggplot(aes(year, need, group = subject)) +
  geom_line(colour = "grey60") +
  geom_point(aes(colour = year == last_year), size = 1.6) +
  scale_colour_manual(values = c(`TRUE` = "#d62728", `FALSE` = "grey40"),
                      guide = "none") +
  facet_wrap(~ subject, scales = "free_y", ncol = 4) +
  scale_y_continuous(labels = comma) +
  labs(
    title    = "PGITT trainee need by secondary subject, 2021/22 to 2026/27",
    subtitle = paste0("2026/27 highlighted in red. Source: DfE."),
    x = NULL, y = "Trainees needed"
  ) +
  theme_minimal(base_size = 10) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 7),
        strip.text  = element_text(face = "bold"))

ggsave(file.path(out, "fig_pgitt_secondary_subjects.png"),
       p_sec, width = 11, height = 8, dpi = 200)

# 5c. Bar chart: % change 2025/26 -> 2026/27 by secondary subject
p_change <- secondary |>
  mutate(subject = fct_reorder(subject, chg_vs_prev_pct)) |>
  ggplot(aes(subject, chg_vs_prev_pct,
             fill = chg_vs_prev_pct < 0)) +
  geom_col() +
  geom_text(aes(label = paste0(ifelse(chg_vs_prev_pct > 0, "+", ""),
                               chg_vs_prev_pct, "%")),
            hjust = ifelse(secondary$chg_vs_prev_pct[order(secondary$chg_vs_prev_pct)] < 0, 1.1, -0.1),
            size = 3) +
  coord_flip() +
  scale_fill_manual(values = c(`TRUE` = "#d62728", `FALSE` = "#2ca02c"),
                    guide = "none") +
  labs(
    title    = "Change in PGITT trainee need: 2025/26 -> 2026/27",
    subtitle = "Secondary subjects, % change vs prior year",
    x = NULL, y = "% change"
  ) +
  theme_minimal(base_size = 11)

ggsave(file.path(out, "fig_pgitt_pct_change.png"),
       p_change, width = 8, height = 7, dpi = 200)

message("\nWrote charts to: ", out)
