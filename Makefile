.PHONY: deps test figures run etl

deps:  ## Install the dashboard's R packages
	Rscript -e 'install.packages(c("shiny","shinydashboard","DT","dplyr","lubridate","plotly","ggplot2","scales","purrr","arrow","stringr"))'

test:  ## Syntax check + scoring-engine unit tests (base R, no packages or data)
	Rscript tests/run_tests.R

figures:  ## Rebuild docs/figures/scoring_weights.png from app/R/config.R
	Rscript scripts/make_figures.R

run:  ## Start the dashboard (set DATA_FILE to the .RData written by the ETL)
	Rscript -e 'shiny::runApp("app", port = 3838)'

etl:  ## Run the ETL (needs the internal data warehouse and ~/.creds.R)
	Rscript -e 'rmarkdown::render("etl/processing_data.Rmd")'
