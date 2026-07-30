# Version 1.4 correction summary

The previous workflow failed because it assumed fixed category codes for several HABITAT covariates. Values outside those assumed ranges were converted to missing, which could reduce the common model sample to zero. The empty CSV was then re-imported with incorrect column classes, causing the walkability arithmetic error.

Version 1.4 corrects the underlying workflow:

1. only genuinely quantitative variables are converted to numeric;
2. unfamiliar categorical codes are retained as valid factor levels;
3. descriptive labels are applied only when the observed coding matches the documented map;
4. core adjustment variables are prioritised;
5. additional adjustment variables are retained whenever their joint missingness permits an adequate model sample;
6. all inclusion or omission decisions are written to `adjustment_inclusion_report.csv`;
7. RDS files preserve classes between cleaning, checking, modelling and prediction;
8. quality checks explicitly detect empty samples and non-numeric modelling fields before model fitting.

No HABITAT data or derived outputs are included in this repository.
