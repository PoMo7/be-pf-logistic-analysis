# Changelog

## Version 1.4

- Removed brittle assumptions that education, employment, living arrangement and homeownership use only a fixed set of numeric codes.
- Preserved unrecognised but valid HABITAT categorical codes as factor levels instead of converting them to missing values.
- Limited numeric coercion to genuinely quantitative fields.
- Changed the authoritative internal analysis format from CSV to RDS so numeric and factor classes cannot change during re-import.
- Added model-variable missingness and adjustment-inclusion reports.
- Added a guarded fallback that omits additional covariates only when their joint missingness would otherwise leave an unusable model sample; core adjustment variables are prioritised.
- Added explicit checks for an empty model sample, numeric type preservation, both outcome categories and at least two neighbourhood clusters.
- Recorded readr parsing issues in a local report while validating every analysis field separately.
- Updated automated tests for unknown category codes, PF-10 survey missing codes and preserved model-data classes.

## Version 1.3

- Added automatic derivation of IRSD quintiles from `percsed4` when IRSD is absent.
- Preserved the convention `1 = most advantaged` and `5 = most disadvantaged`.

## Version 1.2

- Added a one-time local data configuration script with a Windows file picker.
- Improved configuration-path diagnostics.

## Version 1.1

- Added common HABITAT column aliases and delimiter handling.

## Version 1.0

- Initial code-only portfolio repository.
