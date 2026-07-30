# Processed data

This directory is intentionally empty in the public repository.

When the workflow is run locally with authorised HABITAT data, it creates processed participant-level files including:

- `stayers_analysis.rds` and a local CSV inspection copy;
- `stayers_model_complete_cases.rds` and a local CSV inspection copy;
- `model_metadata.rds`.

The RDS files are the authoritative internal workflow format because they preserve numeric and factor classes. All files in this directory are derived from restricted data and must never be committed or uploaded to GitHub.
