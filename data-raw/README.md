# Raw data are not included

This public repository contains analytical code only. The original HABITAT data are confidential and restricted by data-access conditions, so no raw dataset is distributed here.

Keep authorised source data outside the Git repository and supply the path locally through `BE_PF_RAW_DATA`. Do not place participant-level data, residential locations, identifiers or restricted spatial measures in this folder.

## Required input variables

The workflow expects the authorised local source file to contain:

- identifiers: `participant_id`, `neighid`;
- Wave 4 PF-10 items: `tdavig4`, `tdamod4`, `tdalif4`, `tdasfs4`, `tdaofs4`, `tdaben4`, `tdawkkm4`, `tdawkhk4`, `tdawkm4`, `tdabath4`;
- corresponding Wave 5 PF-10 items ending in `5`;
- built environment: `envconnect41nb4`, `envresidens1nb4`, `envland2use51nb4`;
- covariates: `sex4`, `agecat4`, `edu4`, `empsitu4`, `livarr4`, `homeowner4`, `IRSD`.

The code validates these names before analysis. Category mappings and missing-value codes must still be checked against the authorised project data dictionary.
