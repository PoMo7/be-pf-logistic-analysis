# Code audit

## Data handling

- Restricted HABITAT data must remain outside the Git repository.
- `config.R`, raw data, processed datasets, fitted models, tables and figures are excluded by `.gitignore`.
- The workflow stops when the configured source file is located inside the repository.
- The pre-publication checker searches tracked files for prohibited data and output formats.

## Import and coding safeguards

- Input fields are initially imported as character to avoid type guessing across unrelated confidential variables.
- Only PF-10 items, age, built-environment measures and disadvantage measures are explicitly converted to numeric.
- Valid categorical source codes are preserved as factors. Descriptive labels are applied only when all observed codes match the documented mapping; otherwise levels are retained as `Code X` rather than converted to missing.
- Input parsing problems are written locally to `outputs/tables/import_problems.csv`.
- PF-10 values outside 1, 2 and 3 are treated as survey missing values and reported through a warning.
- IRSD is derived from `percsed4` when absent, with `1 = most advantaged` and `5 = most disadvantaged`.

## Model-sample safeguards

- Baseline PF-10, sex, age, education and IRSD are prioritised as core adjustment variables when they contain usable variation.
- Employment, living arrangement and homeownership are retained when their combined missingness permits an adequate model sample.
- Any omitted adjustment variable is documented in `adjustment_inclusion_report.csv`.
- Missingness and observed variation are documented in `model_variable_missingness.csv`.
- Complete-case neighbourhood sizes are rechecked after model-sample construction.
- The workflow requires at least 30 complete observations, both outcome categories and at least two neighbourhood clusters.

## Type and modelling safeguards

- RDS is the authoritative internal format, preserving numeric and factor classes between workflow stages.
- Quality checks verify that all quantitative modelling fields remain numeric.
- `pfcha2 = 1` consistently represents stable or improved physical functioning.
- The composite walkability index is never included in the same model as its exact component measures.
- Logistic models use neighbourhood-clustered robust covariance estimates.
- Adjusted predicted-probability confidence intervals are calculated on the logit scale before transformation.
- Automated tests cover input aliases, category preservation, PF-10 scoring, IRSD direction, model convergence, probability bounds and internal data classes.
