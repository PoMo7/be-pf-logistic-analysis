source("scripts/00_check_dependencies.R")

model_path <- here::here("outputs", "models", "logistic_models.rds")
data_path <- here::here("data", "stayers_model_complete_cases.rds")

if (!file.exists(model_path) || !file.exists(data_path)) {
  stop("Model objects or model data are missing. Run scripts/04_logistic_regression.R first.", call. = FALSE)
}

models <- readRDS(model_path)
model_data <- readRDS(data_path)


make_continuous_predictions <- function(model, exposure, data, points = 100L) {
  predictors <- all.vars(stats::delete.response(stats::terms(model)))
  profile <- make_reference_profile(data, predictors)
  exposure_range <- stats::quantile(data[[exposure]], probs = c(0.05, 0.95), na.rm = TRUE)
  exposure_grid <- seq(exposure_range[[1]], exposure_range[[2]], length.out = points)
  newdata <- profile[rep(1L, points), , drop = FALSE]
  newdata[[exposure]] <- exposure_grid
  covariance <- clustered_vcov(model, data$neighid)
  predict_probability_ci(model, newdata, covariance)
}

plot_continuous_prediction <- function(predictions, exposure, x_label, output_name) {
  figure <- ggplot2::ggplot(
    predictions,
    ggplot2::aes(x = .data[[exposure]], y = estimate)
  ) +
    ggplot2::geom_ribbon(
      ggplot2::aes(ymin = conf_low, ymax = conf_high),
      alpha = 0.20
    ) +
    ggplot2::geom_line(linewidth = 1.0) +
    ggplot2::scale_y_continuous(
      limits = c(0, 1),
      labels = scales::label_percent(accuracy = 1)
    ) +
    ggplot2::labs(
      x = x_label,
      y = "Adjusted probability of stable/improved PF-10",
      caption = "Predictions use cluster-robust 95% confidence intervals."
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank())

  ggplot2::ggsave(
    filename = here::here("figures", output_name),
    plot = figure,
    width = 8,
    height = 5,
    dpi = 300
  )
  figure
}

continuous_specs <- list(
  walkability = list(
    model = models$adjusted_walka,
    exposure = "walka4",
    x_label = "Walkability index (standardised composite)",
    filename = "predicted_probability_walkability.png"
  ),
  density = list(
    model = models$adjusted_density,
    exposure = "density4_z",
    x_label = "Residential density (z-score)",
    filename = "predicted_probability_density.png"
  ),
  connectivity = list(
    model = models$adjusted_connectivity,
    exposure = "streetco4_z",
    x_label = "Street connectivity (z-score)",
    filename = "predicted_probability_connectivity.png"
  ),
  land_use_mix = list(
    model = models$adjusted_land_use_mix,
    exposure = "lum4_z",
    x_label = "Land-use mix (z-score)",
    filename = "predicted_probability_land_use_mix.png"
  )
)

continuous_predictions <- purrr::imap(
  continuous_specs,
  function(specification, prediction_name) {
    predictions <- make_continuous_predictions(
      specification$model,
      specification$exposure,
      model_data
    ) |>
      dplyr::mutate(prediction = prediction_name, .before = 1)

    plot_continuous_prediction(
      predictions,
      specification$exposure,
      specification$x_label,
      specification$filename
    )

    predictions
  }
)

quintile_model <- models$adjusted_walka_quintile
quintile_predictors <- all.vars(stats::delete.response(stats::terms(quintile_model)))
quintile_profile <- make_reference_profile(model_data, quintile_predictors)
quintile_newdata <- quintile_profile[rep(1L, 5L), , drop = FALSE]
quintile_newdata$walka4q <- factor(as.character(1:5), levels = as.character(1:5))
quintile_covariance <- clustered_vcov(quintile_model, model_data$neighid)
quintile_predictions <- predict_probability_ci(
  quintile_model,
  quintile_newdata,
  quintile_covariance
) |>
  dplyr::mutate(
    walkability_quintile = factor(
      walka4q,
      levels = as.character(1:5),
      labels = c("Q1 highest", "Q2", "Q3", "Q4", "Q5 lowest")
    )
  )

quintile_figure <- ggplot2::ggplot(
  quintile_predictions,
  ggplot2::aes(x = walkability_quintile, y = estimate)
) +
  ggplot2::geom_point(size = 2.8) +
  ggplot2::geom_errorbar(
    ggplot2::aes(ymin = conf_low, ymax = conf_high),
    width = 0.12
  ) +
  ggplot2::scale_y_continuous(
    limits = c(0, 1),
    labels = scales::label_percent(accuracy = 1)
  ) +
  ggplot2::labs(
    x = "Walkability quintile",
    y = "Adjusted probability of stable/improved PF-10",
    caption = "Q1 is the highest-walkability reference category; 95% CIs are cluster robust."
  ) +
  ggplot2::theme_minimal(base_size = 12) +
  ggplot2::theme(panel.grid.minor = ggplot2::element_blank())

ggplot2::ggsave(
  filename = here::here("figures", "predicted_probability_walkability_quintile.png"),
  plot = quintile_figure,
  width = 8,
  height = 5,
  dpi = 300
)

prediction_workbook <- c(
  purrr::imap(continuous_predictions, ~ .x),
  list(walkability_quintile = quintile_predictions)
)
names(prediction_workbook) <- vapply(names(prediction_workbook), safe_sheet_name, character(1))

writexl::write_xlsx(
  prediction_workbook,
  here::here("outputs", "tables", "predicted_probabilities.xlsx")
)
readr::write_csv(
  dplyr::bind_rows(continuous_predictions),
  here::here("outputs", "tables", "predicted_probabilities_continuous.csv")
)
readr::write_csv(
  quintile_predictions,
  here::here("outputs", "tables", "predicted_probabilities_quintile.csv")
)

message("Predicted probabilities and figures exported.")
