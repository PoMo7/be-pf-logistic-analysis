# Copy this file to config.R and edit the path below.
# config.R is ignored by Git and must not be committed.
# Keep the authorised HABITAT dataset outside the Git repository.

Sys.setenv(
  BE_PF_RAW_DATA = "C:/SecureData/HABITAT/stayers_raw.csv",

  # Use "auto" for automatic delimiter detection. If the file header is
  # imported as one column, replace "auto" with ",", ";", "\\t", or "|".
  BE_PF_DELIMITER = "auto"
)

# Optional explicit mappings. The workflow already recognises common HABITAT
# names: ID/id -> participant_id, habneigh1 -> neighid, irsd -> IRSD,
# streetco -> envconnect41nb4, density -> envresidens1nb4,
# and lum -> envland2use51nb4. Uncomment only when your file uses other names.
# Sys.setenv(
#   BE_PF_PARTICIPANT_ID_COLUMN = "ID",
#   BE_PF_NEIGHBOURHOOD_ID_COLUMN = "habneigh1",
#   BE_PF_IRSD_COLUMN = "IRSD",
#   BE_PF_CONNECTIVITY_COLUMN = "streetco",
#   BE_PF_DENSITY_COLUMN = "density",
#   BE_PF_LAND_USE_MIX_COLUMN = "lum"
# )


# Optional column override. The default HABITAT name is percsed4.
# Sys.setenv(BE_PF_SED_PERCENTILE_COLUMN = "percsed4")

# Optional categorical missing-value codes. Negative HABITAT missing codes are
# excluded by default. Add positive codes only when confirmed by the codebook.
# Sys.setenv(BE_PF_CATEGORICAL_MISSING_CODES = "-999,-99,-9,-8,-7,97,98,99")
