# Built Environment and Physical Functioning: Reproducible R Analysis

[![R](https://img.shields.io/badge/R-%E2%89%A5%204.3-276DC3?logo=r&logoColor=white)](https://www.r-project.org/)
[![Analysis](https://img.shields.io/badge/analysis-logistic%20regression-4C8CB5)](#statistical-analysis)
[![Testing](https://img.shields.io/badge/tests-testthat-success)](#validation-status)
[![Data](https://img.shields.io/badge/data-restricted%20%7C%20not%20included-critical)](#data-availability-and-confidentiality)
[![Licence](https://img.shields.io/badge/licence-MIT-green)](LICENSE)

An end-to-end R workflow examining whether neighbourhood built-environment characteristics are associated with maintaining or improving PF-10 physical functioning among older adults.

> **Portfolio purpose:** This repository demonstrates longitudinal health-outcome construction, transparent data preparation, quality assurance, multivariable logistic regression, neighbourhood-clustered inference, adjusted predicted probabilities, automated testing and confidential-data governance.

**Data availability:** The HABITAT source data are restricted and are not included. This public repository contains analytical code and documentation only.

## Project at a glance

| Item | Description |
|---|---|
| Research domain | Urban health, healthy ageing and neighbourhood environments |
| Study design | Longitudinal analysis using PF-10 at two time points |
| Population | Adults aged 60 years and older who remained at the same residential address |
| Outcome | Stable or improved physical functioning versus decline |
| Main exposures | Walkability, residential density, street connectivity and land-use mix |
| Core method | Binary logistic regression with neighbourhood-clustered robust standard errors |
| Interpretation | Adjusted predicted probabilities with 95% confidence intervals |
| Public contents | Code, tests and documentation; no participant data or derived empirical outputs |

## Research question

> Are neighbourhood walkability and its component measures associated with the probability of maintaining or improving physical functioning over follow-up among adults aged 60 years and older?

## Analytical workflow

```mermaid
flowchart LR
    A[Authorised external data] --> B[Schema and coding validation]
    B --> C[PF-10 scoring at Waves 4 and 5]
    C --> D[Eligibility filtering and recoding]
    D --> E[Quality-assurance checks]
    E --> F[Crude and adjusted logistic models]
    F --> G[Neighbourhood-clustered inference]
    G --> H[Adjusted predicted probabilities]
    H --> I[Local tables, figures and tests]
```

## Technical capabilities demonstrated

| Capability | Implementation in this repository |
|---|---|
| Data preparation | Missing-value handling, IRSD derivation from `percsed4`, eligibility rules, recoding, standardisation and factor-reference control |
| Health-outcome construction | PF-10 item scoring at two waves, wave-specific aggregation and change classification |
| Statistical modelling | Crude and multivariable binary logistic regression |
| Robust inference | Neighbourhood-clustered sandwich covariance estimation |
| Model interpretation | Odds ratios, robust confidence intervals and adjusted predicted probabilities |
| Quality assurance | Range checks, coding-direction checks, cluster-size checks and model diagnostics |
| Reproducibility | Modular scripts, project-relative paths, dependency checks and `testthat` tests |
| Research governance | External restricted-data path, comprehensive `.gitignore` and pre-publication scanning |

## Outcome construction

PF-10 is constructed from ten physical-functioning items at Wave 4 and Wave 5. Missing items are replaced by the participant’s mean across available items within the same wave when at least five items are observed.

The binary outcome is coded as:

- `pfcha2 = 0`: PF-10 declined between Wave 4 and Wave 5;
- `pfcha2 = 1`: PF-10 was unchanged or improved.

The logistic models therefore estimate:

> **`Pr(pfcha2 = 1)` — the probability of stable or improved physical functioning.**

## Built-environment measures

The Wave 4 walkability index is constructed as:

```r
walka4 <- z_density + z_street_connectivity + z_land_use_mix
```

Project-specific category directions are preserved explicitly:

- walkability quintile `1 = highest` and `5 = lowest`;
- neighbourhood disadvantage is derived from `percsed4` when a precomputed `IRSD` variable is absent;
- derived IRSD is coded `1 = most advantaged` and `5 = most disadvantaged`.

The IRSD derivation is performed across the full stayer dataset before the age and neighbourhood-size eligibility filters. Higher `percsed4` values are assigned to lower IRSD numbers, preserving the project convention that category 1 is most advantaged.

## Statistical analysis

The workflow fits:

1. a crude continuous-walkability model;
2. an adjusted continuous-walkability model;
3. an adjusted walkability-quintile model;
4. adjusted models for residential density, street connectivity and land-use mix.

Adjusted models prioritise baseline PF-10, sex, age, education and IRSD. Employment, living arrangement and homeownership are also included when their combined missingness leaves an adequate complete-case sample. Any omission is recorded in a local adjustment-inclusion report. Neighbourhood-clustered robust standard errors account for dependence among participants within the same neighbourhood.

## Key analytical decisions

- Baseline PF-10 is included in adjusted models to account for initial physical-functioning level.
- The event direction is fixed throughout the code: `pfcha2 = 1` means stable or improved functioning.
- The composite walkability index is never entered in the same model as its exact components, avoiding deterministic multicollinearity.
- Models use one validated complete-case sample across specifications. Valid but previously unrecognised category codes are preserved rather than forced into assumed coding ranges. Additional adjustment variables are omitted only when joint missingness would otherwise make the model sample unusable, and every omission is documented.
- Neighbourhood sample sizes are checked again after complete-case filtering.
- Predicted-probability confidence intervals are calculated on the logit scale using the cluster-robust covariance matrix and then transformed to the probability scale.
- RDS files preserve numeric and factor classes between workflow stages, preventing type changes caused by empty or partially parsed CSV files.
- Automated checks detect invalid ranges, missing variables, incorrect IRSD direction, non-numeric modelling fields, empty samples, non-convergence and probabilities outside `[0, 1]`.

## Repository structure

```text
be-pf-logistic-analysis/
├── README.md
├── DATA_CONFIDENTIALITY.md
├── CODE_AUDIT.md
├── TESTING_AND_PUBLISHING_GUIDE.md
├── CV_PROFILE_TEXT.md
├── LICENSE
├── CITATION.cff
├── .gitignore
├── config.example.R
├── run_all.R
├── R/
│   └── functions.R
├── scripts/
│   ├── 00_install_packages.R
│   ├── 00_check_dependencies.R
│   ├── 00_configure_local_data.R
│   ├── 01_inspect_input_structure.R
│   ├── 02_clean_and_recode.R
│   ├── 03_quality_checks.R
│   ├── 04_logistic_regression.R
│   ├── 05_predicted_probabilities.R
│   └── 99_pre_publish_check.R
├── tests/
│   └── testthat/
├── data-raw/README.md
├── data/README.md
├── outputs/README.md
└── figures/README.md
```

## Local execution with authorised data

The authorised dataset must be stored outside the Git repository.

1. Copy `config.example.R` and rename the copy `config.R`.
2. Edit `config.R` to point to the authorised external data file.
3. Install missing packages once:

```r
source("scripts/00_install_packages.R")
```

4. Run the complete workflow:

```r
source("scripts/01_inspect_input_structure.R")
source("run_all.R")
```

The runner stops if the dataset is missing or stored inside the repository. Locally generated data, model objects, tables and figures are excluded from version control.

Detailed instructions are provided in [`TESTING_AND_PUBLISHING_GUIDE.md`](TESTING_AND_PUBLISHING_GUIDE.md).

## Validation approach

The repository includes automated tests for PF-10 scoring, input aliases, preservation of unknown categorical codes, IRSD direction, model-data classes, model convergence and probability bounds. The complete workflow must be validated locally against the authorised HABITAT extract because the source data cannot be distributed with the repository.

A successful local run ends with `BE & PF workflow completed successfully.` and writes quality, missingness, adjustment-inclusion and model-diagnostic reports to the ignored `outputs/tables/` directory.

Because the source data are restricted, external users can inspect and review the full analytical implementation but cannot reproduce the empirical estimates without authorised access to a compatible dataset.

## Data availability and confidentiality

No HABITAT source data, processed participant-level data, fitted model objects, empirical result tables or empirical figures are included.

The repository uses three safeguards:

1. restricted data must be supplied through a local environment variable and stored outside the repository;
2. `.gitignore` excludes common data, model, table, image and archive formats;
3. `scripts/99_pre_publish_check.R` inspects Git-tracked files before publication.

See [`DATA_CONFIDENTIALITY.md`](DATA_CONFIDENTIALITY.md) for details.

## Portfolio relevance

This project provides evidence of capability in:

- population-health and urban-health analytics;
- longitudinal outcome construction;
- reproducible R programming;
- regression modelling and robust inference;
- analytical quality assurance;
- clear statistical interpretation;
- responsible handling of confidential research data.

## Author

**Pouya Molaei**  
Urban health researcher and spatial data analyst  
Melbourne, Australia

Add your public links after publishing:

- GitHub profile: `https://github.com/YOUR-USERNAME`
- LinkedIn: `YOUR-LINKEDIN-URL`
- ORCID: `YOUR-ORCID-URL`
- Google Scholar: `YOUR-GOOGLE-SCHOLAR-URL`

## Citation

Citation metadata are available in [`CITATION.cff`](CITATION.cff).

## Licence

The analytical code is released under the [MIT Licence](LICENSE). Access to the source data is governed separately by the data custodian and applicable ethics, confidentiality and data-use conditions.
