# Marketing Mix Modeling with Meta's Robyn

An end-to-end Marketing Mix Modeling (MMM) pipeline built on [Robyn](https://facebookexperimental.github.io/Robyn/),
Meta's open-source MMM package, applied to synthetic weekly marketing data in the style of
Google's AMSS (Advertising Media Simulation Study) generator — 208 weeks of TV, radio, and
paid-search spend, competitor sales, and revenue.

## Method

1. **EDA** — correlation heatmap across spend channels, competitor sales, and revenue
2. **`robyn_inputs`** — revenue as the dependent variable, geometric adstock, Prophet
   trend/season/holiday decomposition (Germany holiday calendar), competitor sales as a context
   variable
3. **Hyperparameter search** — 2,000 iterations × 5 trials across adstock/saturation parameters
   for all three media channels
4. **Model selection** — `robyn_outputs` with automatic Pareto-front selection and clustering;
   model `1_23_1` chosen from the Pareto set as the representative model
5. **Budget allocation scenarios** — two `robyn_allocator` runs against the selected model,
   exploring how reallocating spend affects predicted response

## Results

Historical spend and ROI per channel, pulled directly from the model `1_23_1` allocator output
(not estimated):

| Channel | Share of historical spend | Historical ROI |
|---|---|---|
| TV | 84.9% | 2.89 |
| Paid search | 13.6% | 10.21 |
| Radio | 1.5% | 149.4 |

TV dominates historical spend by a wide margin despite having the lowest measured ROI of the
three channels; radio is a tiny sliver of spend with a disproportionately high measured ROI —
exactly the kind of imbalance MMM is meant to surface.

**Two different reallocation scenarios exist in this repo's history, with genuinely different
outcomes — both reported, not cherry-picked:**

- **`Robyn_202304210240_init/1_23_1_reallocated.csv`** — a **budget-neutral** reallocation (total
  spend held fixed at the historical ~$2.48M/period, only the *mix* changes): shifting spend from
  TV (−8.9%) toward radio and paid search (+50% each, hitting their upper bound) produces a real,
  meaningful **+22.2% lift in total predicted response**. This is the standout result: moving money
  from the lowest-ROI channel to the two higher-ROI ones, without spending any more overall,
  meaningfully increases predicted revenue.
- **`Robyn_202304210349_init/1_23_1_reallocated.csv`** — matches what `src/marketing_mix_modeling.R`
  produces **as currently saved** (`total_budget = 100000`, roughly 300x smaller than the model's
  ~$2.48M/period historical spend). Since the allocator can only move each channel within its
  allowed bounds, it can't actually reach $100,000 — every channel instead hits its widest allowed
  cut (−50%), landing at ~$1.24M/period, still far above the nominal target, for a **−36.2% total
  response outcome**. This isn't a "cut your budget" recommendation; it's what happens when an
  illustrative demo budget is set far below the data's actual scale.

The favorable +22.2% result came from an earlier version of the allocator call (before
`total_budget` was hardcoded to 100000 in the script now saved here) — it's not reproducible by
re-running `src/marketing_mix_modeling.R` as currently written, only from the preserved
`0240_init` output. Both are genuine, unedited Robyn outputs; kept side by side rather than
presenting only the more flattering number.

## Model-run history

- **`Robyn_202304210240_init/`** — the initial training run (`robyn_run` + `robyn_outputs`), the
  only folder with the full 4-model Pareto candidate set (`1_20_7`, `1_23_1`, `1_27_7`, `2_45_5`)
  plus convergence and hyperparameter-sampling diagnostic plots. Also holds the budget-neutral
  reallocation result (+22.2% lift) described above.
- **`Robyn_202304210349_init/`** — a later export of the selected model (`1_23_1`) together with
  the constrained-budget reallocation scenario (−36.2%) that matches the script as currently saved.
- **`RobynModel-1_23_1.json`** (project root) — the serialized selected-model export, referenced
  directly by `src/marketing_mix_modeling.R`'s second allocator example (`json_file =`).

Two intermediate export folders (`Robyn_202304210342_init`, `Robyn_202304210345_init`) were checked
via checksum against `0349_init` and confirmed byte-identical duplicate re-exports of the same
model, with no unique content — relocated to `excluded-not-for-portfolio/` rather than kept as
unexplained clutter.

## What's not here

- `MongoDB.docx` — unrelated file (a ChatGPT-generated NoSQL/MongoDB slide outline), no connection
  to this project. Relocated.
- `MyProject.docx`, `MyProject.tex` — redundant alternate-format renders of the exact same 19-line
  R Markdown stub kept here as `notebooks/MyProject.Rmd` (+ its `.html` render). Relocated.
- `.RData`, `.Rhistory` — R session leftovers. Relocated.

Nothing was deleted — all moved to `excluded-not-for-portfolio/` with an `MMM-Robyn-` prefix.

## How to run

```r
install.packages("Robyn")  # + ggplot2, reshape2

# with working directory set to this project's root:
source("src/marketing_mix_modeling.R")
```

Note: `robyn_outputs()` in the script has `plot_folder = "Desktop"`, a leftover from the original
author's machine — it controls where Robyn additionally writes its own timestamped run folder, not
where this repo's existing output lives. Change it to `"."` (the project root) if re-running.

## Data

`data/simulated_marketing_data.csv` — 208 weeks (2016-01-03 to 2019-12-22) of synthetic marketing
data: TV/radio/paid-search spend, competitor sales, and revenue. Synthetic and safe to publish
as-is.

## Project structure

```
src/
  marketing_mix_modeling.R       Full pipeline: EDA, Robyn setup, training, allocation
notebooks/
  MyProject.Rmd                  Minimal EDA stub (title + head/tail)
  MyProject.html                 Rendered version of the above
data/
  simulated_marketing_data.csv   Synthetic weekly marketing data
Robyn_202304210240_init/         Initial training run (full Pareto candidate set)
Robyn_202304210349_init/         Final model export + budget-reallocation scenario
RobynModel-1_23_1.json           Selected model export, referenced by src/
```

## License

MIT — see [LICENSE](LICENSE).
