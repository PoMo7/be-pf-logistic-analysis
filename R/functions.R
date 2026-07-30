# Reusable functions ------------------------------------------------------

check_required_columns <- function(data, required, data_name = deparse(substitute(data))) {
  missing_columns <- setdiff(required, names(data))
  if (length(missing_columns) > 0L) {
    stop(
      sprintf(
        "%s is missing required columns: %s",
        data_name,
        paste(missing_columns, collapse = ", ")
      ),
      call. = FALSE
    )
  }
  invisible(TRUE)
}


# Confidential input import and canonical column mapping -----------------

normalise_column_names <- function(data) {
  cleaned <- names(data)
  cleaned <- sub("^\\ufeff", "", cleaned)
  cleaned <- trimws(cleaned)
  names(data) <- cleaned
  data
}

resolve_column_alias <- function(data, canonical, candidates, required = TRUE) {
  candidates <- unique(c(canonical, candidates))
  present <- candidates[candidates %in% names(data)]

  if (length(present) == 0L) {
    if (required) {
      stop(
        sprintf(
          "Could not locate '%s'. Accepted names: %s",
          canonical,
          paste(candidates, collapse = ", ")
        ),
        call. = FALSE
      )
    }
    return(data)
  }

  # Prefer the canonical name when it is already present. Otherwise require
  # one unambiguous alias, then rename it without altering the source file.
  selected <- if (canonical %in% present) canonical else present[[1L]]
  if (!(canonical %in% names(data))) {
    names(data)[names(data) == selected] <- canonical
  }

  data
}

canonicalise_habitat_columns <- function(data) {
  configured <- function(key) {
    value <- Sys.getenv(key, unset = "")
    if (nzchar(value)) value else character()
  }

  required_alias_map <- list(
    participant_id = c(
      configured("BE_PF_PARTICIPANT_ID_COLUMN"),
      "ID", "id"
    ),
    neighid = c(
      configured("BE_PF_NEIGHBOURHOOD_ID_COLUMN"),
      "habneigh1"
    ),
    envconnect41nb4 = c(
      configured("BE_PF_CONNECTIVITY_COLUMN"),
      "streetco", "streetco4"
    ),
    envresidens1nb4 = c(
      configured("BE_PF_DENSITY_COLUMN"),
      "density", "density4"
    ),
    envland2use51nb4 = c(
      configured("BE_PF_LAND_USE_MIX_COLUMN"),
      "lum", "lum4"
    )
  )

  optional_alias_map <- list(
    IRSD = c(
      configured("BE_PF_IRSD_COLUMN"),
      "irsd"
    ),
    percsed4 = c(
      configured("BE_PF_SED_PERCENTILE_COLUMN"),
      "percsed4", "PERCSED4"
    )
  )

  data <- normalise_column_names(data)

  for (canonical in names(required_alias_map)) {
    data <- resolve_column_alias(
      data = data,
      canonical = canonical,
      candidates = required_alias_map[[canonical]],
      required = TRUE
    )
  }

  for (canonical in names(optional_alias_map)) {
    data <- resolve_column_alias(
      data = data,
      canonical = canonical,
      candidates = optional_alias_map[[canonical]],
      required = FALSE
    )
  }

  if (!("IRSD" %in% names(data)) && !("percsed4" %in% names(data))) {
    stop(
      paste0(
        "Could not locate neighbourhood disadvantage information. ",
        "Provide either an existing IRSD variable or percsed4, from which ",
        "IRSD quintiles will be derived."
      ),
      call. = FALSE
    )
  }

  data
}

read_confidential_input <- function(path) {
  delimiter_setting <- Sys.getenv("BE_PF_DELIMITER", unset = "auto")
  delimiter <- if (identical(tolower(delimiter_setting), "auto")) {
    NULL
  } else if (identical(delimiter_setting, "\\t")) {
    "\t"
  } else {
    delimiter_setting
  }

  imported <- suppressWarnings(
    readr::read_delim(
      file = path,
      delim = delimiter,
      na = c("", "NA", ".", "-99", "-999"),
      col_types = readr::cols(.default = readr::col_character()),
      trim_ws = TRUE,
      name_repair = "minimal",
      show_col_types = FALSE,
      progress = FALSE
    )
  )

  import_problems <- readr::problems(imported)
  attr(imported, "import_problems") <- import_problems
  imported <- normalise_column_names(imported)

  # A one-column import with separators still embedded in the header almost
  # always means the delimiter was wrong. Stop with an actionable message.
  if (ncol(imported) == 1L && grepl("[,;\\t|]", names(imported)[[1L]])) {
    stop(
      paste0(
        "The input header was read as one column, indicating an incorrect delimiter. ",
        "Set BE_PF_DELIMITER in config.R to ',', ';', '\\t', or '|' as appropriate. ",
        "The detected header began: ", substr(names(imported)[[1L]], 1L, 120L)
      ),
      call. = FALSE
    )
  }

  canonicalise_habitat_columns(imported)
}

coerce_numeric_columns <- function(data, columns) {
  check_required_columns(data, columns)

  missing_tokens <- c("", "NA", "N/A", "NULL", ".", "-7", "-8", "-9", "-99", "-999")

  for (column in columns) {
    original <- data[[column]]
    text <- trimws(as.character(original))
    text[toupper(text) %in% toupper(missing_tokens)] <- NA_character_

    # parse_number is deliberately used instead of parse_double. It safely
    # handles numeric fields exported with harmless labels or grouping marks,
    # while still identifying values that contain no usable number.
    parsed <- suppressWarnings(
      readr::parse_number(
        text,
        na = missing_tokens,
        locale = readr::locale(grouping_mark = ",")
      )
    )
    invalid <- !is.na(text) & is.na(parsed)

    if (any(invalid)) {
      examples <- unique(text[invalid])
      examples <- utils::head(examples, 5L)
      stop(
        sprintf(
          "%s contains values that cannot be interpreted numerically: %s",
          column,
          paste(examples, collapse = ", ")
        ),
        call. = FALSE
      )
    }

    parsed[!is.finite(parsed)] <- NA_real_
    data[[column]] <- parsed
  }

  data
}

normalise_category_values <- function(x) {
  text <- trimws(as.character(x))
  configured_missing <- Sys.getenv(
    "BE_PF_CATEGORICAL_MISSING_CODES",
    unset = "-999,-99,-9,-8,-7"
  )
  missing_tokens <- unique(c(
    "", "NA", "N/A", "NULL", ".",
    trimws(strsplit(configured_missing, ",", fixed = TRUE)[[1L]])
  ))
  text[toupper(text) %in% toupper(missing_tokens)] <- NA_character_

  # CSV exports often turn integer codes into strings such as "1.0". Restore
  # those to stable integer labels without altering genuine text categories.
  numeric_value <- suppressWarnings(as.numeric(text))
  integer_text <- !is.na(text) & !is.na(numeric_value) &
    grepl("^[+-]?[0-9]+([.]0+)?$", text) &
    abs(numeric_value - round(numeric_value)) < 1e-8
  text[integer_text] <- as.character(as.integer(round(numeric_value[integer_text])))
  text
}

make_adjustment_factor <- function(
  x,
  variable_name,
  code_labels = NULL,
  preferred_reference = NULL
) {
  values <- normalise_category_values(x)
  observed <- unique(values[!is.na(values)])

  if (length(observed) == 0L) {
    return(factor(rep(NA_character_, length(values))))
  }

  use_labels <- !is.null(code_labels) &&
    length(code_labels) > 0L &&
    all(observed %in% names(code_labels))

  if (use_labels) {
    displayed <- unname(code_labels[values])
    ordered_codes <- names(code_labels)[names(code_labels) %in% observed]
    factor_levels <- unname(code_labels[ordered_codes])
  } else {
    numeric_observed <- suppressWarnings(as.numeric(observed))
    if (all(!is.na(numeric_observed))) {
      ordered_values <- observed[order(numeric_observed)]
      displayed <- ifelse(is.na(values), NA_character_, paste0("Code ", values))
      factor_levels <- paste0("Code ", ordered_values)
    } else {
      ordered_values <- sort(observed)
      displayed <- values
      factor_levels <- ordered_values
    }
  }

  result <- factor(displayed, levels = unique(factor_levels))

  if (!is.null(preferred_reference) && preferred_reference %in% levels(result)) {
    result <- stats::relevel(result, ref = preferred_reference)
  }

  attr(result, "source_variable") <- variable_name
  result
}

summarise_model_variable <- function(data, variables) {
  check_required_columns(data, variables)

  dplyr::bind_rows(lapply(variables, function(variable) {
    x <- data[[variable]]
    observed <- x[!is.na(x)]
    tibble::tibble(
      variable = variable,
      class = class(x)[1L],
      non_missing = length(observed),
      missing = sum(is.na(x)),
      percent_missing = 100 * mean(is.na(x)),
      distinct_observed = dplyr::n_distinct(observed)
    )
  }))
}

standardise_numeric <- function(x, variable_name = deparse(substitute(x))) {
  if (!is.numeric(x)) {
    stop(sprintf("%s must be numeric.", variable_name), call. = FALSE)
  }
  x_sd <- stats::sd(x, na.rm = TRUE)
  if (!is.finite(x_sd) || x_sd == 0) {
    stop(sprintf("%s has zero or undefined variance.", variable_name), call. = FALSE)
  }
  as.numeric((x - mean(x, na.rm = TRUE)) / x_sd)
}

score_pf10 <- function(data, item_names, min_answered = 5L) {
  check_required_columns(data, item_names)

  item_data <- data[, item_names, drop = FALSE]
  item_matrix <- as.matrix(item_data)
  invalid <- !is.na(item_matrix) & !(item_matrix %in% c(1, 2, 3))

  if (any(invalid)) {
    invalid_values <- sort(unique(item_matrix[invalid]))
    warning(
      sprintf(
        "PF-10 values outside 1, 2, 3 were treated as missing: %s",
        paste(utils::head(invalid_values, 10L), collapse = ", ")
      ),
      call. = FALSE
    )
    item_matrix[invalid] <- NA_real_
  }

  score_matrix <- matrix(
    c(0, 50, 100)[match(item_matrix, c(1, 2, 3))],
    nrow = nrow(item_data),
    ncol = ncol(item_data),
    dimnames = list(NULL, item_names)
  )

  answered <- rowSums(!is.na(score_matrix))
  participant_mean <- rowMeans(score_matrix, na.rm = TRUE)
  participant_mean[answered == 0L] <- NA_real_

  missing_positions <- which(is.na(score_matrix), arr.ind = TRUE)
  if (nrow(missing_positions) > 0L) {
    score_matrix[missing_positions] <- participant_mean[missing_positions[, "row"]]
  }

  pf10 <- rowMeans(score_matrix, na.rm = TRUE)
  pf10[answered < min_answered] <- NA_real_

  if (any(pf10 < 0 | pf10 > 100, na.rm = TRUE)) {
    stop("Calculated PF-10 scores fall outside 0-100.", call. = FALSE)
  }

  pf10
}

highest_first_quintile <- function(x) {
  if (!is.numeric(x)) {
    stop("Quintile input must be numeric.", call. = FALSE)
  }
  q <- dplyr::ntile(dplyr::desc(x), 5L)
  factor(q, levels = 1:5)
}


derive_irsd_from_percsed4 <- function(x) {
  if (!is.numeric(x)) {
    stop("percsed4 must be numeric before deriving IRSD.", call. = FALSE)
  }

  observed <- !is.na(x)
  if (sum(observed) < 5L) {
    stop("At least five non-missing percsed4 values are required to derive IRSD quintiles.", call. = FALSE)
  }

  # HABITAT percsed4 is ordered so that higher values indicate greater
  # socioeconomic advantage. We therefore reverse the ascending quintile
  # number so the project convention remains 1 = most advantaged and
  # 5 = most disadvantaged.
  breaks <- stats::quantile(
    x[observed],
    probs = seq(0, 1, by = 0.2),
    na.rm = TRUE,
    names = FALSE,
    type = 7
  )

  irsd <- rep(NA_integer_, length(x))

  if (length(unique(breaks)) == 6L) {
    ascending_quintile <- cut(
      x[observed],
      breaks = breaks,
      labels = FALSE,
      include.lowest = TRUE
    )
    irsd[observed] <- 6L - ascending_quintile
  } else {
    warning(
      paste0(
        "percsed4 contains tied quantile break points. ",
        "Using rank-based quintiles so IRSD can still be derived."
      ),
      call. = FALSE
    )
    irsd[observed] <- dplyr::ntile(dplyr::desc(x[observed]), 5L)
  }

  if (!all(irsd[observed] %in% 1:5)) {
    stop("Derived IRSD values fall outside 1-5.", call. = FALSE)
  }

  irsd
}

mode_value <- function(x) {
  observed <- x[!is.na(x)]
  if (length(observed) == 0L) {
    stop("Cannot calculate a mode from an all-missing variable.", call. = FALSE)
  }
  tab <- table(observed, useNA = "no")
  names(tab)[which.max(tab)]
}

make_reference_profile <- function(data, variables) {
  check_required_columns(data, variables)

  values <- lapply(data[, variables, drop = FALSE], function(x) {
    if (is.numeric(x)) {
      return(stats::median(x, na.rm = TRUE))
    }
    if (is.factor(x)) {
      return(factor(mode_value(x), levels = levels(x)))
    }
    if (is.character(x)) {
      return(mode_value(x))
    }
    stop(sprintf("Unsupported prediction variable class: %s", class(x)[1]), call. = FALSE)
  })

  tibble::as_tibble(values)
}

fit_logistic_model <- function(formula, data) {
  captured_warnings <- character()

  model <- withCallingHandlers(
    stats::glm(
      formula = formula,
      data = data,
      family = stats::binomial(link = "logit"),
      control = stats::glm.control(maxit = 100, epsilon = 1e-8),
      na.action = stats::na.fail,
      x = TRUE,
      y = TRUE,
      model = TRUE
    ),
    warning = function(w) {
      captured_warnings <<- c(captured_warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )

  attr(model, "fit_warnings") <- unique(captured_warnings)
  model
}

clustered_vcov <- function(model, cluster) {
  if (length(cluster) != stats::nobs(model)) {
    stop("Cluster vector is not aligned with model observations.", call. = FALSE)
  }
  if (length(unique(cluster)) < 2L) {
    stop("At least two clusters are required for clustered standard errors.", call. = FALSE)
  }

  sandwich::vcovCL(model, cluster = cluster, type = "HC1")
}

tidy_clustered_logit <- function(model, cluster, conf_level = 0.95) {
  covariance <- clustered_vcov(model, cluster)
  coefficients <- stats::coef(model)
  keep <- !is.na(coefficients)
  coefficients <- coefficients[keep]
  covariance <- covariance[keep, keep, drop = FALSE]

  standard_errors <- sqrt(diag(covariance))
  z_statistics <- coefficients / standard_errors
  p_values <- 2 * stats::pnorm(abs(z_statistics), lower.tail = FALSE)
  critical_value <- stats::qnorm(1 - (1 - conf_level) / 2)
  conf_low <- coefficients - critical_value * standard_errors
  conf_high <- coefficients + critical_value * standard_errors

  tibble::tibble(
    term = names(coefficients),
    estimate_log_odds = unname(coefficients),
    robust_std_error = unname(standard_errors),
    z_value = unname(z_statistics),
    p_value = unname(p_values),
    conf_low_log_odds = unname(conf_low),
    conf_high_log_odds = unname(conf_high),
    odds_ratio = exp(unname(coefficients)),
    or_conf_low = exp(unname(conf_low)),
    or_conf_high = exp(unname(conf_high))
  )
}

binary_auc <- function(observed, predicted) {
  if (!all(observed %in% c(0, 1))) {
    stop("Observed outcome must contain only 0 and 1.", call. = FALSE)
  }
  n1 <- sum(observed == 1)
  n0 <- sum(observed == 0)
  if (n1 == 0L || n0 == 0L) {
    return(NA_real_)
  }
  ranks <- rank(predicted, ties.method = "average")
  (sum(ranks[observed == 1]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

model_performance <- function(model) {
  observed <- model$y
  predicted <- stats::fitted(model)
  null_deviance <- model$null.deviance
  residual_deviance <- model$deviance

  tibble::tibble(
    n = stats::nobs(model),
    events = sum(observed == 1),
    non_events = sum(observed == 0),
    aic = stats::AIC(model),
    mcfadden_r2 = ifelse(null_deviance > 0, 1 - residual_deviance / null_deviance, NA_real_),
    brier_score = mean((observed - predicted)^2),
    auc = binary_auc(observed, predicted)
  )
}

model_diagnostics <- function(fitted_model, model_name) {
  if (!inherits(fitted_model, "glm")) {
    stop(
      sprintf(
        "Model '%s' must be a fitted glm object; received class: %s.",
        model_name,
        paste(class(fitted_model), collapse = ", ")
      ),
      call. = FALSE
    )
  }

  fit_warnings <- attr(fitted_model, "fit_warnings")
  if (is.null(fit_warnings) || length(fit_warnings) == 0L) {
    fit_warnings <- "None"
  } else {
    fit_warnings <- paste(fit_warnings, collapse = " | ")
  }

  coefficients <- stats::coef(fitted_model)
  fitted_values <- stats::fitted(fitted_model)

  # Evaluate model components before constructing the tibble. In tibble(),
  # columns are evaluated sequentially, so a column named `model` would
  # otherwise mask a function argument with the same name.
  convergence_status <- isTRUE(fitted_model$converged)
  iteration_count <- fitted_model$iter
  maximum_coefficient <- max(abs(coefficients), na.rm = TRUE)
  proportion_below <- mean(fitted_values < 0.001)
  proportion_above <- mean(fitted_values > 0.999)

  tibble::tibble(
    model = model_name,
    converged = convergence_status,
    iterations = iteration_count,
    maximum_absolute_coefficient = maximum_coefficient,
    proportion_fitted_below_0_001 = proportion_below,
    proportion_fitted_above_0_999 = proportion_above,
    warnings = fit_warnings
  )
}

predict_probability_ci <- function(model, newdata, covariance, conf_level = 0.95) {
  model_terms <- stats::delete.response(stats::terms(model))
  model_frame <- stats::model.frame(
    model_terms,
    data = newdata,
    xlev = model$xlevels,
    na.action = stats::na.pass
  )
  design <- stats::model.matrix(
    model_terms,
    data = model_frame,
    contrasts.arg = model$contrasts
  )

  coefficient_names <- names(stats::coef(model))
  missing_columns <- setdiff(coefficient_names, colnames(design))
  if (length(missing_columns) > 0L) {
    additions <- matrix(
      0,
      nrow = nrow(design),
      ncol = length(missing_columns),
      dimnames = list(NULL, missing_columns)
    )
    design <- cbind(design, additions)
  }
  design <- design[, coefficient_names, drop = FALSE]

  beta <- stats::coef(model)
  linear_predictor <- as.vector(design %*% beta)
  linear_variance <- rowSums((design %*% covariance) * design)
  linear_standard_error <- sqrt(pmax(linear_variance, 0))
  critical_value <- stats::qnorm(1 - (1 - conf_level) / 2)

  dplyr::bind_cols(
    tibble::as_tibble(newdata),
    tibble::tibble(
      estimate = stats::plogis(linear_predictor),
      conf_low = stats::plogis(linear_predictor - critical_value * linear_standard_error),
      conf_high = stats::plogis(linear_predictor + critical_value * linear_standard_error)
    )
  )
}

safe_sheet_name <- function(x) {
  x <- gsub("[\\\\/:*?\\[\\]]", "_", x)
  substr(x, 1L, 31L)
}
