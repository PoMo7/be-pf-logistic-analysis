# Testing and Publishing Guide

This guide covers local testing with authorised confidential data and publication of the code-only repository through GitHub Desktop on Windows.

## A. Test the repository safely in RStudio

### 1. Extract and open the project

Extract the ZIP into a new folder. Do not merge it with an earlier folder that contains HABITAT data. Double-click `be-pf-logistic-analysis.Rproj`, then confirm:

```r
getwd()
file.exists("run_all.R")
```

The working directory should end with `be-pf-logistic-analysis`, and `file.exists()` should return `TRUE`.

### 2. Keep the authorised dataset outside the repository

Use a secure location such as:

```text
C:/SecureData/HABITAT/stayers_raw.csv
```

Do not place the dataset in `data-raw/`, `data/` or any other repository folder.

### 3. Configure the local data path

Run:

```r
source("scripts/00_configure_local_data.R")
```

Select the authorised HABITAT file in the Windows file picker. This creates a local `config.R`, which is ignored by Git.

### 4. Install required packages

Run once:

```r
source("scripts/00_install_packages.R")
```

A warning that a package was built under a slightly newer R patch version is generally non-fatal when the package loads successfully.

### 5. Inspect the input structure

```r
source("scripts/01_inspect_input_structure.R")
```

The inspection should confirm the participant identifier, neighbourhood identifier, built-environment measures and `percsed4`. It also reports non-missing counts and distinct values for the adjustment variables without exporting participant data.

### 6. Run the complete workflow

```r
source("run_all.R")
```

A successful run ends with:

```text
BE & PF workflow completed successfully.
Confidential data and generated outputs remain excluded by .gitignore.
```

### 7. Confirm the expected local outputs

```r
files_to_check <- c(
  "data/stayers_analysis.rds",
  "data/stayers_model_complete_cases.rds",
  "data/model_metadata.rds",
  "outputs/models/logistic_models.rds",
  "outputs/tables/model_variable_missingness.csv",
  "outputs/tables/adjustment_inclusion_report.csv",
  "outputs/tables/logistic_regression_results.xlsx",
  "outputs/tables/model_diagnostics.csv",
  "outputs/tables/predicted_probabilities.xlsx"
)

data.frame(
  file = files_to_check,
  exists = file.exists(files_to_check)
)
```

Every `exists` value should be `TRUE`.

### 8. Confirm the model sample and adjustment set

```r
model_data <- readRDS("data/stayers_model_complete_cases.rds")
metadata <- readRDS("data/model_metadata.rds")

nrow(model_data)
metadata$adjustment_terms
table(model_data$pfcha2)
```

The model dataset must contain observations, both outcome categories and the adjustment terms reported by the workflow.

### 9. Confirm model convergence

```r
models <- readRDS("outputs/models/logistic_models.rds")

vapply(
  models,
  function(x) isTRUE(x$converged),
  logical(1)
)
```

All values should be `TRUE`.

### 10. Run the confidentiality check

The project must first be a Git repository. After GitHub Desktop creates it, run:

```r
source("scripts/99_pre_publish_check.R")
```

Expected message:

```text
Pre-publication confidentiality check passed: no prohibited files are tracked.
```

Do not publish when this check fails.

## B. Create the Git repository with GitHub Desktop

### 1. Open GitHub Desktop

Sign in to the GitHub account you want to use professionally.

### 2. Add the project folder

Select:

```text
File → Add local repository
```

Choose the extracted `be-pf-logistic-analysis` folder.

When GitHub Desktop says that the folder is not yet a Git repository, choose the option to create a repository there.

### 3. Repository details

Use:

```text
Name: be-pf-logistic-analysis
Description: Reproducible R workflow for built-environment characteristics and change in PF-10 physical functioning.
```

Do not generate another README, `.gitignore` or licence because they are already included.

### 4. Review every file before committing

Acceptable tracked contents include:

- `.R` scripts;
- `.md` documentation;
- `.gitignore`;
- `LICENSE`;
- `CITATION.cff`;
- the `.Rproj` file;
- `repository_manifest.json`.

Do not commit:

- `.csv`, `.xlsx`, `.sav`, `.dta` or other datasets;
- `.rds`, `.RData` or fitted models;
- empirical figures;
- `config.R`;
- archives such as `.zip`;
- participant identifiers, addresses or coordinates.

### 5. Make the first commit

Commit summary:

```text
Initial code-only BE-PF analysis portfolio
```

Description:

```text
Add reproducible PF-10 construction, data validation, logistic regression, neighbourhood-clustered inference, predicted probabilities, automated tests and confidentiality safeguards. No source data or empirical outputs are included.
```

### 6. Run the pre-publication check again

In RStudio:

```r
source("scripts/99_pre_publish_check.R")
```

Only proceed when it passes.

### 7. Publish

In GitHub Desktop, select `Publish repository`.

Use the repository name:

```text
be-pf-logistic-analysis
```

Make it public only after the tracked-file review and confidentiality check pass.

## C. Improve the GitHub presentation

On the repository page, add these topics:

```text
r
urban-health
built-environment
epidemiology
logistic-regression
predicted-probabilities
reproducible-research
healthy-ageing
longitudinal-data
research-data-governance
```

Update the placeholder professional links near the bottom of `README.md`, commit the changes and push them.

Pin the repository to your GitHub profile using the profile's pin-customisation control.

## D. Add GitHub to the CV

Use the main GitHub profile link in the CV header:

```text
LinkedIn | GitHub | ORCID | Google Scholar
```

A suggested project entry is included in `CV_PROFILE_TEXT.md`.

## E. Before every future push

1. Review GitHub Desktop's changed-file list.
2. Run:

```r
source("scripts/99_pre_publish_check.R")
```

3. Confirm that `config.R`, data, models and empirical outputs are absent.
4. Commit and push only after all checks pass.


## Reliable local data setup

Run `source("scripts/00_configure_local_data.R")` once. Select the authorised external file in the Windows file picker. The helper validates the location and writes the ignored `config.R` file automatically. Then run `source("scripts/01_inspect_input_structure.R")`.
