library(Robyn)
packageVersion("Robyn")

data <- read.csv("simulated_marketing_data.csv")
data("dt_prophet_holidays")

head(data)
tail(data)

library(ggplot2)
library(reshape2)

# Calculate the correlation matrix
corr_matrix <- cor(data[, c("tv_S", "radio_S", "paid_search_S", "competitor_sales", "revenue")])

# Convert the correlation matrix to a data frame
corr_df <- reshape2::melt(corr_matrix)

# Plot a heatmap with values
ggplot(corr_df, aes(x = Var1, y = Var2, fill = value)) +
  geom_tile() +
  geom_text(aes(label = round(value, 2)), color = "black", size = 4) +
  scale_fill_gradient(low = "white", high = "blue") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust=1)) +
  ggtitle("Correlation Heatmap") +
  xlab("Variables") + ylab("Variables") +
  labs(fill = "Correlation") +
  coord_fixed()

plot(data$tv_S)


inputs <- robyn_inputs(  dt_input = data,
                         dt_holidays = dt_prophet_holidays,
                         date_var = "DATE", # date format must be "2020-01-01"
                         dep_var = "revenue", # there should be only one dependent variable
                         dep_var_type = "revenue", # "revenue" (ROI) or "conversion" (CPA)
                         prophet_vars = c("trend", "season", "holiday"), # "trend","season", "weekday" & "holiday"
                         prophet_country = "DE", # input one country. dt_prophet_holidays includes 59 countries by default
                         context_vars = c("competitor_sales"), # e.g. competitors, discount, unemployment etc
                         paid_media_spends = c("tv_S", "radio_S", "paid_search_S"), # mandatory input
                         paid_media_vars = c("tv_S", "radio_S", "paid_search_S"),
                         window_start = "2016-01-03",
                         window_end = "2019-12-22",
                         adstock = "geometric")
  
inputs

hyper_names(adstock = inputs$adstock, all_media = inputs$all_media)

plot_adstock(plot = FALSE)
plot_saturation(plot = FALSE)

hyper_limits()

hyperparameters <- list(
  radio_S_alphas = c(0.5, 3),
  radio_S_gammas = c(0.3, 1),
  radio_S_thetas = c(0.1, 0.4),
  
  paid_search_S_alphas = c(0.5, 3),
  paid_search_S_gammas = c(0.3, 1),
  paid_search_S_thetas = c(0.1, 0.4),
  
  tv_S_alphas = c(0.5, 3),
  tv_S_gammas = c(0.3, 1),
  tv_S_thetas = c(0.3, 0.8)
)

InputCollect <- robyn_inputs(InputCollect = inputs, hyperparameters = hyperparameters)
print(InputCollect)

outputs <- robyn_run(  InputCollect = InputCollect, 
                       cores = NULL, 
                       iterations = 2000,
                       trials =5,
                       ts_validation = TRUE, 
                       add_penalty_factor = FALSE )

outputs

## Check MOO (multi-objective optimization) convergence plots
outputs$convergence$moo_distrb_plot
outputs$convergence$moo_cloud_plot

if (outputs$ts_validation) outputs$ts_validation_plot

## Calculate Pareto fronts, cluster and export results and plots. See ?robyn_outputs
OutputCollect <- robyn_outputs(
  InputCollect, outputs,
  pareto_fronts = "auto", # automatically pick how many pareto-fronts to fill min_candidates (100)
  # min_candidates = 100, # top pareto models for clustering. Default to 100
  # calibration_constraint = 0.1, # range c(0.01, 0.1) & default at 0.1
  csv_out = "pareto", # "pareto", "all", or NULL (for none)
  clusters = TRUE, # Set to TRUE to cluster similar models by ROAS. See ?robyn_clusters
  export = TRUE, # this will create files locally
  plot_folder = "Desktop", # path for plots exports and files creation
  plot_pareto = TRUE # Set to FALSE to deactivate plotting and saving model one-pagers
)
print(OutputCollect)

select_model <- "1_23_1"
myOnePager <- robyn_onepagers(InputCollect, OutputCollect, select_model, export = FALSE)
ExportedModel <- robyn_write(InputCollect, OutputCollect, select_model, export = TRUE)
ExportedModel

# Example 2: maximize response for latest 10 periods with given spend
AllocatorCollect2 <- robyn_allocator(
  InputCollect = InputCollect,
  OutputCollect = OutputCollect,
  select_model = select_model,
  date_range = "last_10", # Last 10 periods, same as c("2018-10-22", "2018-12-31")
  total_budget = 100000, # Total budget for date_range period simulation
  channel_constr_low = c(0.7, 0.75, 0.60),
  channel_constr_up = c(1.2, 1.5, 1.5),
  channel_constr_multiplier = 5, # Customise bound extension for wider insights
  scenario = "max_historical_response",
  export = TRUE
)
print(AllocatorCollect2)
plot(AllocatorCollect2)

# Example 4: Customize target_value for ROAS or CPA (using json_file)
json_file = "RobynModel-1_23_1.json"
AllocatorCollect4 <- robyn_allocator(
  # InputCollect = InputCollect,
  # OutputCollect = OutputCollect,
  json_file = json_file, # Using json file from robyn_write() for allocation
  dt_input = data,
  dt_holidays = dt_prophet_holidays,
  date_range = NULL, # Default last month as initial period
  scenario = "max_response_expected_spend",
  expected_spend = 100000,
  expected_spend_days = 90,
  target_value = 2, # Customize target ROAS or CPA value
  export = TRUE
)
print(AllocatorCollect4)
plot(AllocatorCollect4)





