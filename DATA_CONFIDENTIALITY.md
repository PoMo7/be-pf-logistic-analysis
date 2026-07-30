# Data confidentiality and repository boundaries

## Publicly included

- R scripts and reusable functions
- tests of scoring and modelling logic
- project documentation
- package-installation instructions
- empty folder documentation

## Publicly excluded

- original HABITAT data
- processed participant-level datasets
- participant identifiers and location information
- fitted model objects
- regression and prediction exports
- figures derived from restricted data
- archives that could contain any of the above

## Local workflow

The authorised dataset must be stored outside the repository. The public code reads its location from the `BE_PF_RAW_DATA` environment variable. `config.R` can set this variable locally and is excluded by `.gitignore`.

The workflow creates processed data and outputs in local repository folders, but those folders are ignored. A pre-publication check is provided in `scripts/99_pre_publish_check.R` to detect prohibited tracked files.

## Important limitation

`.gitignore` prevents new untracked files from being added normally. It does not automatically remove files that Git was already tracking. If confidential files were ever committed, they must be removed from Git tracking and possibly from repository history before publication.
