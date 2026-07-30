# Publishing the code-only repository

## 1. Keep the old working folder private

Do not publish the previous folder that contains HABITAT data or generated datasets. Keep it as a private local research workspace until you have confirmed whether it has ever been committed.

## 2. Use this clean folder as the public repository

Extract the code-only ZIP into a new folder, such as:

`C:/Users/YourName/Documents/GitHub/be-pf-logistic-analysis-code-only`

Do not copy `data-raw`, `data`, `outputs` or `figures` from the old folder into the new folder.

## 3. Review the code

Open `be-pf-logistic-analysis.Rproj`. Confirm that the repository contains scripts, tests and documentation only.

## 4. Create the Git repository

In GitHub Desktop, choose **File > Add local repository** and select the new code-only folder. If GitHub Desktop says it is not a repository, choose **create a repository here**.

## 5. Run the confidentiality check

From RStudio:

```r
source("scripts/99_pre_publish_check.R")
```

Publish only if the result says that the check passed.

## 6. Review GitHub Desktop

The Changes panel must not show participant data, CSV/XLSX/SAV/DTA files, RDS model objects, figures or archives. It is acceptable to see the README files inside the empty data/output folders.

## 7. Commit and publish

Use a commit message such as:

`Initial code-only BE-PF analysis workflow`

Publish the repository as public only after the confidentiality check passes.

## 8. Run locally with authorised data

Keep the source dataset outside the repository. Copy `config.example.R` to `config.R`, edit the secure external path, and run:

```r
source("run_all.R")
```

`config.R`, processed data and generated outputs remain excluded from Git.


## Reliable local data setup

Run `source("scripts/00_configure_local_data.R")` once. Select the authorised external file in the Windows file picker. The helper validates the location and writes the ignored `config.R` file automatically. Then run `source("scripts/01_inspect_input_structure.R")`.
