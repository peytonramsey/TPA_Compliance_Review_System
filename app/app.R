# TPA Risk Monitoring - TPA Oversight Dashboard (Optimized)

library(shiny)
library(shinydashboard)
library(DT)
library(dplyr)
library(lubridate)
library(plotly)
library(ggplot2)
library(scales)
library(purrr)
library(arrow)

# DEMO APPLICATION NOTICE
# This is an anonymized version of a real insurance oversight dashboard
# All company names, proprietary systems, and business-specific details
# have been replaced with generic equivalents for demonstration purposes

# Configuration and helper functions live in app/R/ (sourced automatically by Shiny).

# =============================================================================
# UI DEFINITION
# =============================================================================

ui <- dashboardPage(
    dashboardHeader(title = "Insurance Oversight"),
    create_sidebar(),
    dashboardBody(
        tabItems(
            # Dashboard Tab
            tabItem(tabName = "dashboard",
                    create_value_box_row(c("total_items", "pending_items", "completed_items", "in_progress_items", "flagged_items", "dollar_risk_items")),
                    fluidRow(create_standard_box(textOutput("monthly_title"), DT::dataTableOutput("monthly_review_table")))),

            # Summary Tab
            tabItem(tabName = "summary",
                    fluidRow(valueBoxOutput("summary_overall_score")),
                    fluidRow(
                        create_standard_box("Overall Performance Summary", uiOutput("overall_performance_summary"), "primary", 6),
                        create_standard_box("Current Status", uiOutput("current_status_summary"), "info", 6)
                    ),
                    fluidRow(
                        create_standard_box("Risk & Exceptions", uiOutput("risk_exceptions_summary"), "warning", 6),
                        create_standard_box("Follow-Up Summary", uiOutput("financial_overview_summary"), "success", 6)                    )),

            # Details Tab
            tabItem(tabName = "details",
                    fluidRow(
                        create_standard_box("Contract Activity Details", list(
                            conditionalPanel("input.monthly_review_table_rows_selected.length > 0",
                                             h4(textOutput("selected_contract_header")),
                                             DT::dataTableOutput("detailed_data_table"),
                                             div(style = "margin-bottom: 15px;",
                                                 h4("Review Mode"),
                                                 radioButtons("review_mode", "", choices = c("Activity Review" = "activity", "Title Review" = "title"), selected = "activity", inline = TRUE)),
                                             h4(textOutput("checklist_header")),
                                             div(id = "checklist_container", uiOutput("dynamic_checklist"))),
                            conditionalPanel("input.monthly_review_table_rows_selected.length == 0",
                                             h4("Select an item from the dashboard to view details"))
                        ), "primary", 8),
                        create_standard_box("Scoring & Actions", list(
                            conditionalPanel("input.monthly_review_table_rows_selected.length > 0",
                                             actionButton("score_contract", "Score Contract", class = "btn-primary", style = "margin-bottom: 15px; width: 100%;"),
                                             h5("Contract Score"), verbatimTextOutput("contract_score_display"), br(),
                                             selectInput("status_update", "Update Status:", choices = c("Pending Review", "In Progress", "Completed", "Flagged")),
                                             fluidRow(
                                                 column(6, actionButton("save_review", "Save Review", class = "btn-success", style = "width: 100%;")),
                                                 column(6, actionButton("flag_item", "Flag Item", class = "btn-warning", style = "width: 100%;"))
                                             ),
                                             textInput("reviewer_name", "Reviewer Name:", value = "Current User", placeholder = "Enter your name"),
                                             textAreaInput("review_notes", "Review Notes:", placeholder = "Enter detailed review notes...", rows = 4),                                             h5("Follow-up Actions"),
                                             checkboxGroupInput("followup_actions", "", choices = c("Contact customer" = "contact", "Request documentation" = "docs", "Escalate to supervisor" = "escalate", "Schedule follow-up" = "followup")),
                                             h5("Contract Summary"), verbatimTextOutput("contract_summary")),
                            conditionalPanel("input.monthly_review_table_rows_selected.length == 0", p("Select a contract to view scoring and actions."))
                        ), "warning", 4)
                    )),

            # Risk Tab
            tabItem(tabName = "risk",
                    # KPI and filters row
                    fluidRow(
                        column(2),  # offset for centering
                        valueBoxOutput("avg_quality_score"),
                        valueBoxOutput("total_contracts_reviewed"),
                        column(2)   # offset for centering
                    ),
                    fluidRow(
                        column(2),  # offset for centering
                        column(8, box(title = "Risk Analysis Filters", status = "info", solidHeader = TRUE, width = NULL,
                                      fluidRow(
                                          column(6, selectInput("risk_activity_filter", "Activity Types:",
                                                                choices = CHOICES$activity, selected = "all", multiple = TRUE, selectize = TRUE)),
                                          column(6, selectInput("risk_month_filter", "Months:",
                                                                choices = NULL, selected = NULL, multiple = TRUE, selectize = TRUE))
                                      ),
                                      actionButton("apply_risk_filters", "Apply Filters", class = "btn-primary", style = "width: 100%; margin-top: 10px;")
                        )),
                        column(2)   # offset for centering
                    ),


                    # Performance summary table
                    fluidRow(create_standard_box("Activity Type Performance Summary",
                                                 DT::dataTableOutput("activity_performance_table"), "danger", 12)),

                    # Charts row 1
                    fluidRow(
                        create_standard_box("Quality Score Trends",
                                            plotlyOutput("quality_trends_chart", height = "300px"), "warning", 6),
                        create_standard_box("Review Status Distribution", list(
                            checkboxGroupInput("status_distribution_filter", "Include Statuses:",
                                               choices = c("Pending Review", "In Progress", "Completed", "Flagged"),
                                               selected = c("Pending Review", "In Progress", "Completed", "Flagged"),
                                               inline = TRUE),
                            plotlyOutput("status_distribution", height = "300px")
                        ), "info", 6)
                    ),

                    # Charts row 2
                    fluidRow(
                        create_standard_box("Multi-Period Quality Analysis", list(
                            div(style = "font-size: 12px; color: #666; margin-bottom: 10px;",
                                "Note: Numbers in parentheses show review count for each period."),
                            plotlyOutput("multi_period_chart", height = "350px")
                        ), "primary", 8),
                        create_standard_box("Activity Type Distribution",
                                            plotlyOutput("activity_breakdown", height = "350px"), "success", 4)
                    )
            ),

            # Correspondence & Ad Hoc Tab
            tabItem(tabName = "correspondence_adhoc",
                    fluidRow(
                        create_standard_box("Correspondence & Ad Hoc Review Form", list(
                            fluidRow(
                                column(6, textInput("correspondence_adhoc_contract_id", "Contract ID:", placeholder = "Enter contract number")),
                                column(6, selectInput("correspondence_adhoc_check_type", "Check Type:", choices = c("Correspondence" = "correspondence", "Ad Hoc Review" = "adhoc", "Other" = "other")))
                            ),
                            textInput("correspondence_adhoc_reviewer", "Reviewer Name:", value = "Current User"),
                            h4("Quality Assessment Checklist"),
                            div(id = "correspondence_adhoc_checklist_container", uiOutput("correspondence_adhoc_dynamic_checklist"))
                        ), "primary", 8),
                        create_standard_box("Scoring & Save", list(
                            actionButton("score_correspondence_adhoc", "Score Review", class = "btn-primary", style = "width: 100%; margin-bottom: 15px;"),
                            verbatimTextOutput("correspondence_adhoc_score_display"),
                            selectInput("correspondence_adhoc_status", "Status:", choices = c("Completed", "In Progress", "Flagged")),
                            textAreaInput("correspondence_adhoc_notes", "Additional Notes:", rows = 3),
                            actionButton("save_correspondence_adhoc", "Save Review", class = "btn-success", style = "width: 100%;")
                        ), "warning", 4)
                    ),
                    fluidRow(create_standard_box("Correspondence & Ad Hoc Review History", DT::dataTableOutput("correspondence_adhoc_review_table"), "info"))),

            # History Tab
            tabItem(tabName = "history",
                    fluidRow(create_standard_box("Review History", DT::dataTableOutput("review_history_table"), "primary")))
        )
    )
)

# =============================================================================
# SERVER LOGIC
# =============================================================================

server <- function(input, output, session) {
    # Data initialization
    load_data()

    app_state <- reactiveValues(
        current_month_range = get_prior_month_range(),
        saved_reviews = load_saved_reviews()
    )

    # Make activity_data reactive to always use latest saved reviews
    activity_data <- reactive({
        base_activity_data <- create_full_activity_data()
        merge_activity_with_reviews(base_activity_data, app_state$saved_reviews)
    })

    # Add filter trigger at top of server function (after reactiveValues)
    filter_trigger <- reactiveVal(0)

    # Force initial filter trigger
    observe({
        if (filter_trigger() == 0) {
            filter_trigger(1)
        }
    })

    # Unified data reactives
    enriched_activity_data <- reactive({
        req(activity_data())
        add_dollar_amounts(activity_data(),
                           input$high_dollar_threshold %||% CONFIG$default_high_threshold,
                           input$low_dollar_threshold %||% CONFIG$default_low_threshold)
    })


    monthly_filtered_data <- reactive({
        filter_trigger()

        data <- enriched_activity_data() %>%
            filter(cycle_date >= app_state$current_month_range$start & cycle_date <= app_state$current_month_range$end)

        if (input$activity_type != "all") data <- data %>% filter(activity_type == input$activity_type)
        if (input$review_status_filter != "all") data <- data %>% filter(review_status == input$review_status_filter)
        if (input$contract_search != "") data <- data %>% filter(grepl(input$contract_search, contract_id, ignore.case = TRUE))
        if (input$show_dollar_risks_only) data <- data %>% filter(dollar_risk %in% c("High Dollar", "Low Dollar"))

        # Amount filtering
        if (!is.null(input$min_amount) && !is.na(input$min_amount)) {
            data <- data %>% filter(amount >= input$min_amount)
        }
        if (!is.null(input$max_amount) && !is.na(input$max_amount)) {
            data <- data %>% filter(amount <= input$max_amount)
        }
        if (input$exclude_zero_amounts) {
            data <- data %>% filter(amount > 0)
        }

        if (input$poly_company != "all") {
            company_contracts <- policies %>%
                filter(Policy_Contract_Company == input$poly_company) %>%
                distinct(Policy_Contract_Number) %>% pull(Policy_Contract_Number)
            data <- data %>% filter(contract_id %in% company_contracts)
        }

        # Group by contract_id and activity_type, take most recent record per combination
        data <- data %>%
            arrange(desc(cycle_date)) %>%
            distinct(contract_id, activity_type, .keep_all = TRUE)

        data
    })


    get_all_completed_reviews <- reactive({
        req(app_state$saved_reviews)
        app_state$saved_reviews %>%
            filter(review_status == "Completed" & !is.na(quality_score)) %>%
            mutate(review_date = as.Date(review_date))
    })

    # Shared risk filter reactive
    risk_filtered_data <- eventReactive(input$apply_risk_filters, {
        historical_reviews <- get_historical_reviews()

        if (nrow(historical_reviews) == 0) return(historical_reviews)

        # Apply activity filter
        if (!is.null(input$risk_activity_filter) && !"all" %in% input$risk_activity_filter) {
            historical_reviews <- historical_reviews %>%
                filter(activity_type %in% input$risk_activity_filter)
        }

        # Apply month filter
        if (!is.null(input$risk_month_filter) && length(input$risk_month_filter) > 0) {
            selected_months <- as.Date(input$risk_month_filter)
            historical_reviews <- historical_reviews %>%
                filter(floor_date(as.Date(cycle_date), "month") %in% selected_months)
        }

        historical_reviews
    }, ignoreNULL = FALSE)

    # Month navigation


    # Month navigation observers
    month_buttons <- list(prev_month = -1, next_month = 1)
    for(button_name in names(month_buttons)) {
        local({
            direction <- month_buttons[[button_name]]
            button <- button_name
            observeEvent(input[[button]], {
                current_start <- app_state$current_month_range$start
                new_start <- current_start + months(direction)
                app_state$current_month_range <- list(start = new_start, end = ceiling_date(new_start, "month") - days(1))
                filter_trigger(filter_trigger() + 1)
            })
        })
    }

    observeEvent(input$apply_filters, {
        filter_trigger(filter_trigger() + 1)
    })

    output$current_month_display <- renderText({
        if (!is.null(app_state$pending_month_range)) {
            format(app_state$pending_month_range$start, "%B %Y")
        } else {
            format(app_state$current_month_range$start, "%B %Y")
        }
    })

    output$monthly_title <- renderText({
        paste("Items Requiring Review -", format(app_state$current_month_range$start, "%B %Y"))
    })

    # Value boxes
    create_value_boxes <- function(data) {
        list(
            total_items = valueBox(nrow(data), "Total Contracts", icon = icon("list"), color = "blue"),
            pending_items = valueBox(nrow(filter(data, review_status == "Pending Review")), "Pending Review", icon = icon("clock"), color = "aqua"),
            completed_items = valueBox(nrow(filter(data, review_status == "Completed")), "Completed Review", icon = icon("check"), color = "olive"),
            in_progress_items = valueBox(nrow(filter(data, review_status == "In Progress")), "Review In Progress", icon = icon("clock"), color = "yellow"),
            flagged_items = valueBox(nrow(filter(data, review_status == "Flagged")), "Flagged Items", icon = icon("exclamation-triangle"), color = "red"),
            dollar_risk_items = valueBox(nrow(filter(data, dollar_risk %in% c("High Dollar", "Low Dollar"))), "Dollar Risk Items", icon = icon("dollar-sign"), color = "purple")
        )
    }

    value_boxes <- reactive({ create_value_boxes(monthly_filtered_data()) })

    # Loop for standard value boxes
    observe({
        boxes <- value_boxes()
        for(box_name in names(boxes)) {
            local({
                name <- box_name
                output[[name]] <- renderValueBox({ boxes[[name]] })
            })
        }
    })

    # Special value boxes (these have custom logic)
    output$total_contracts_reviewed <- renderValueBox({
        completed_data <- get_all_completed_reviews()
        total_count <- nrow(completed_data)
        color <- if (total_count >= 100) "green" else if (total_count >= 50) "yellow" else "red"
        valueBox(value = total_count, subtitle = "Total Contracts Reviewed", icon = icon("file-check"), color = color)
    })
    # Main data table
    output$monthly_review_table <- DT::renderDataTable({
        data <- monthly_filtered_data() %>%
            select(
                'Contract ID' = contract_id,
                'Activity Type' = activity_type,
                'Cycle Date' = cycle_date,
                amount,
                'Dollar Risk' = dollar_risk,
                'Review Status' = review_status
            )

        dt_table <- DT::datatable(data, options = list(pageLength = 25, scrollX = TRUE, selection = 'single'), rownames = FALSE) %>%
            formatCurrency("amount", currency = "$", digits = 2) %>%
            formatStyle("Dollar Risk", backgroundColor = styleEqual(c("High Dollar", "Low Dollar"), c("#ffcccb", "#fffacd")))

        dt_table
    })

    # Contract details
    selected_row_data <- reactive({
        if (length(input$monthly_review_table_rows_selected) > 0) {
            return(monthly_filtered_data()[input$monthly_review_table_rows_selected, ])
        }
        NULL
    })

    output$selected_contract_header <- renderText({
        selected_row <- selected_row_data()
        if (!is.null(selected_row)) {
            person_info <- get_contract_names(selected_row$contract_id)
            paste("Contract:", selected_row$contract_id, "| Activity:", selected_row$activity_type, "| Owner:", person_info)
        }
    })

    get_detail_data <- function(selected_row) {
        activity_type <- selected_row$activity_type
        contract_id <- selected_row$contract_id

        detail_data <- switch(activity_type,
                              "transactions" = {
                                  transactions %>%
                                      filter(Transaction_Contract_Number == contract_id) %>%
                                      select(-matches("Transaction_TPA", ignore.case = TRUE))
                              },
                              "disbursements" = {
                                  disbursements %>%
                                      filter(Disbursement_Contract_Number == contract_id) %>%
                                      select(-matches("Disbursement_TPA", ignore.case = TRUE))
                              },
                              "claims" = {
                                  claims %>%
                                      filter(Claims_Contract_Number == contract_id) %>%
                                      select(-matches("Claims_TPA", ignore.case = TRUE))
                              },
                              "automated_activity" = {
                                  automated_activity %>%
                                      filter(Activity_Contract_Number == contract_id) %>%
                                      select(-matches("Activity_TPA", ignore.case = TRUE))
                              },
                              "policies" = {
                                  policies %>%
                                      filter(Policy_Contract_Number == contract_id) %>%
                                      select(-matches("Policy_TPA", ignore.case = TRUE))
                              },
                              "life_values" = {
                                  life_values %>%
                                      filter(Life_Contract_Number == contract_id) %>%
                                      select(-matches("Life_TPA", ignore.case = TRUE))
                              },
                              "annuity_values" = {
                                  annuity_values %>%
                                      filter(Annuity_Contract_ID == contract_id)
                              },
                              data.frame(Message = "No detail data available")
        )

        # Clean and format the data
        if (nrow(detail_data) > 0 && "Message" %in% names(detail_data) == FALSE) {
            # Hide unwanted columns (all Role_, Name_, Agent_ columns)
            detail_data <- detail_data %>%
                select(-matches("^Role_|^Name_|^Agent_", ignore.case = TRUE))

            # Clean up specific values
            detail_data <- detail_data %>%
                mutate(across(everything(), ~case_when(
                    is.character(.x) & toupper(.x) %in% c("UNK", "UNKNOWN") ~ "Not Available",
                    is.character(.x) & .x == "" ~ "Not Available",
                    .x == "2999-12-31" ~ "Not Available",
                    .x == "1900-01-01" ~ "Not Available",
                    TRUE ~ as.character(.x)
                )))
        }
    }


    get_contract_names <- function(contract_id) {
        contract_parties <- get_contract_parties(contract_id) %>%
            filter(Role_Contract_ID == contract_id)



        # Try owner first, fallback to first person (same logic as contract summary)
        primary_person <- contract_parties %>% filter(party_type == "Owner") %>% slice(1)
        if(nrow(primary_person) == 0) {
            primary_person <- contract_parties %>% slice(1)
        }

        if(nrow(primary_person) == 0) return("No names found")

        info_summary <- paste0(
            primary_person$display_name,
            if_else(!is.na(primary_person$Name_DOB), paste0(" (DOB: ", primary_person$Name_DOB, ")"), ""),
            if_else(!is.na(primary_person$Name_Email), paste0(" | ", primary_person$Name_Email), "")
        )

        return(info_summary)
    }

    output$detailed_data_table <- DT::renderDataTable({
        selected_row <- selected_row_data()
        if (!is.null(selected_row)) {
            detail_data <- get_detail_data(selected_row)

            # Set different hidden columns based on activity type
            hidden_columns <- switch(selected_row$activity_type,
                                     "transactions" = c("Transaction_Number"),
                                     "claims" = c("Claims_Claim_ID"),
                                     "disbursements" = c("Disbursement_Number", "Disbursement_Name_ID", "Disbursement_Allocation_Percent"),
                                     "automated_activity" = c("Activity_Name_ID"),
                                     c()  # default: no hidden columns
            )

            dt_options <- list(pageLength = 10, scrollX = TRUE)

            # Only add columnDefs if there are columns to hide
            if (length(hidden_columns) > 0) {
                dt_options$columnDefs <- list(list(visible = FALSE, targets = hidden_columns))
            }

            dt_table <- DT::datatable(detail_data, options = dt_options, rownames = FALSE)
            format_dt_table(dt_table, detail_data)
        }
    })

    # Checklist management
    output$checklist_header <- renderText({
        if (input$review_mode == "activity") "Activity Review Checklist" else "Title Quality Review Checklist"
    })

    output$dynamic_checklist <- renderUI({
        selected_row <- selected_row_data()
        if (!is.null(selected_row)) {
            activity_type <- if (input$review_mode == "activity") selected_row$activity_type else "titles"
            checklist_data <- CHECKLISTS[[activity_type]] %||% CHECKLISTS$default
            weights <- CATEGORY_WEIGHTS[[activity_type]] %||% CATEGORY_WEIGHTS$default
            generate_checklist_ui(checklist_data, weights, "checklist_")
        }
    })

    # Scoring
    contract_score <- reactive({
        calculate_unified_score("checklist_",
                                if (input$review_mode == "activity") selected_row_data()$activity_type else "titles",
                                input)
    })

    observeEvent(input$score_contract, {
        score_data <- contract_score()
        selected_row <- selected_row_data()

        if (!is.null(selected_row)) {


            status_msg <- if (score_data$pass) "PASSED" else "FAILED"
            showNotification(paste("Contract scored:", score_data$score, "% -", status_msg),
                             type = if (score_data$pass) "success" else "warning")
        }
    })

    output$contract_score_display <- renderText({
        score_data <- contract_score()
        status <- if (score_data$pass) "PASS" else "FAIL"

        category_text <- ""
        if (length(score_data$category_details) > 0) {
            for (category in names(score_data$category_details)) {
                details <- score_data$category_details[[category]]
                weighted_score <- round(score_data$category_scores[[category]], 1)
                category_text <- paste0(category_text, stringr::str_to_title(category), ": ",
                                        details$checked, "/", details$total, " (", details$percentage, "%) = ", weighted_score, " pts\n")
            }
        }

        paste("Overall Score:", score_data$score, "%\nStatus:", status, "\n\nCategory Breakdown:\n", category_text)
    })

    output$contract_summary <- renderText({
        selected_row <- selected_row_data()
        if (!is.null(selected_row)) {
            contract_id <- selected_row$contract_id

            tryCatch({
                # Get all roles for this contract
                all_roles <- agent_name_role_lookup %>%
                    filter(Role_Contract_ID == contract_id) %>%
                    filter(!grepl("rep", Role_Type, ignore.case = TRUE)) %>%
                    mutate(
                        display_name = case_when(
                            !is.na(Name_First_Name) & !is.na(Name_Legal_Name) &
                                Name_First_Name != "" & Name_Legal_Name != "" ~
                                paste(Name_First_Name, Name_Legal_Name),
                            !is.na(Name_Legal_Name) & Name_Legal_Name != "" ~ Name_Legal_Name,
                            TRUE ~ paste("ID:", Role_Name_ID)
                        ),
                        has_rider = !is.na(Role_Rider_Code) & Role_Rider_Code != "",
                        allocation_display = ifelse(!is.na(Role_Allocation_Percent),
                                                    paste0(Role_Allocation_Percent, "%"), "N/A"),
                        relationship_display = ifelse(!is.na(Role_Relationship_Code) & Role_Relationship_Code != -999,
                                                      Role_Relationship_Code, "N/A")
                    ) %>%
                    arrange(Role_Type, display_name)

                if (nrow(all_roles) == 0) {
                    return("No role information available for this contract")
                }

                # Build role details section
                role_details <- ""
                for (i in 1:nrow(all_roles)) {
                    role <- all_roles[i, ]

                    # Special case for "bene info on file"
                    if (!is.na(role$Name_Legal_Name) && tolower(role$Name_Legal_Name) == "bene info on file") {
                        role_details <- paste0(role_details, role$Role_Type, ": bene info on file\n")
                        next
                    }


                    # Skip allocation and relationship for org roles
                    if (tolower(role$Role_Type) == "org") {
                        role_line <- paste0(role$Role_Type, ": ", role$display_name)
                    } else {
                        # Build role line with non-N/A values only
                        role_parts <- c(paste0(role$Role_Type, ": ", role$display_name))

                        if (role$allocation_display != "N/A") {
                            role_parts <- c(role_parts, paste("Allocation:", role$allocation_display))
                        }

                        if (role$relationship_display != "N/A") {
                            role_parts <- c(role_parts, paste("Relationship:", role$relationship_display))
                        }

                        role_line <- paste(role_parts, collapse = " | ")
                    }

                    role_line <- paste(role_parts, collapse = " | ")

                    # Add rider info if present
                    if (role$has_rider) {
                        role_line <- paste0(role_line, " | Rider: ", role$Role_Rider_Code)
                    }

                    # Add agent organization if this is an agent role
                    if (is_agent_role(role$Role_Type) && !is.na(role$Agent_Organization_Name)) {
                        role_line <- paste0(role_line, " | Org: ", role$Agent_Organization_Name)
                    }

                    role_details <- paste0(role_details, role_line, "\n")
                }

                # Get policy and activity summary
                policy_info <- policies %>% filter(Policy_Contract_Number == contract_id) %>% slice(1)
                policy_summary <- if(nrow(policy_info) > 0) {
                    paste0(policy_info$Policy_Product_Description %||% "Unknown Product",
                           ifelse(!is.na(policy_info$Policy_Issue_Date),
                                  paste0(" (Issued: ", policy_info$Policy_Issue_Date, ")"), ""))
                } else "No Policy Info"

                # Activity counts
                trans_count <- nrow(transactions %>% filter(Transaction_Contract_Number == contract_id))
                disb_count <- nrow(disbursements %>% filter(Disbursement_Contract_Number == contract_id))
                claim_count <- nrow(claims %>% filter(Claims_Contract_Number == contract_id))

                # Check for any riders on this contract
                contract_riders <- all_roles %>% filter(has_rider) %>% pull(Role_Rider_Code) %>% unique()
                rider_summary <- if(length(contract_riders) > 0) {
                    paste0("\nRiders: ", paste(contract_riders, collapse = ", "))
                } else "\nRiders: None"

                # TPA sources
                tpa_sources <- all_roles %>% filter(!is.na(Role_TPA)) %>% pull(Role_TPA) %>% unique()
                tpa_summary <- if(length(tpa_sources) > 0) {
                    paste0("\nTPA Sources: ", paste(tpa_sources, collapse = ", "))
                } else ""

                # Check for agents (only show for comm rep or serv rep roles)
                agent_roles <- all_roles %>%
                    filter(is_agent_role(Role_Type)) %>%
                    select(display_name, Agent_Organization_Name) %>%
                    distinct()

                agent_summary <- if(nrow(agent_roles) > 0) {
                    agent_text <- agent_roles %>%
                        mutate(agent_info = paste0(display_name,
                                                   ifelse(!is.na(Agent_Organization_Name),
                                                          paste0(" (", Agent_Organization_Name, ")"), ""))) %>%
                        pull(agent_info) %>%
                        paste(collapse = ", ")
                    paste0("\nAgents: ", agent_text)
                } else ""

                formatted_amount <- ifelse(is.na(selected_row$amount) | selected_row$amount == 0,
                                           "$0.00", dollar(selected_row$amount, accuracy = 0.01))

                paste("Contract Summary:",
                      "\n--- Policy Info ---",
                      "\nProduct:", policy_summary,
                      rider_summary,
                      tpa_summary,
                      agent_summary,
                      "\n--- All Contract Roles ---",
                      "\n", role_details,
                      "\n--- Activity Summary ---",
                      "\nTransactions:", trans_count,
                      "\nDisbursements:", disb_count,
                      "\nClaims:", claim_count,
                      "\nLast Activity:", selected_row$cycle_date,
                      "\nAmount:", formatted_amount,
                      "\nDollar Risk:", selected_row$dollar_risk)

            }, error = function(e) {
                paste("Error loading contract summary:", e$message)
            })
        } else {
            "Select a contract to view summary"
        }
    })

    # Save review action
    observeEvent(input$save_review, {
        selected_row <- selected_row_data()
        score_data <- contract_score()

        if (!is.null(selected_row)) {
            followup_string <- paste(input$followup_actions, collapse = ", ")

            review_record <- data.frame(
                contract_id = selected_row$contract_id, activity_type = selected_row$activity_type, original_id = selected_row$original_id,
                cycle_date = selected_row$cycle_date, review_status = input$status_update, quality_score = score_data$score,
                checklist_completed = score_data$checked, checklist_total = score_data$total, quality_pass = score_data$pass,
                review_notes = ifelse(is.null(input$review_notes) || input$review_notes == "", "", input$review_notes),
                follow_up_actions = followup_string, reviewed_by = input$reviewer_name %||% "Current User", review_date = Sys.Date(),
                review_mode = input$review_mode, regulatory_score = NA, financial_score = NA, process_score = NA,
                category_scores = paste(names(score_data$category_scores), unlist(score_data$category_scores), sep = ":", collapse = ";"),
                stringsAsFactors = FALSE
            )

            app_state$saved_reviews <- save_review_to_parquet(review_record)


            showNotification("Review saved successfully!", type = "message")
            updateTextAreaInput(session, "review_notes", value = "")
            updateCheckboxGroupInput(session, "followup_actions", selected = character(0))

            # Add this line:
            filter_trigger(filter_trigger() + 1)
        }
    })

    observeEvent(input$flag_item, {
        selected_row <- selected_row_data()
        if (!is.null(selected_row)) {
            review_record <- data.frame(
                contract_id = selected_row$contract_id, activity_type = selected_row$activity_type, original_id = selected_row$original_id,
                cycle_date = selected_row$cycle_date, review_status = "Flagged", quality_score = NA_real_,
                checklist_completed = NA_integer_, checklist_total = CONFIG$default_checklist_total, quality_pass = FALSE,
                review_notes = "FLAGGED: Requires additional review", follow_up_actions = "escalate", reviewed_by = "Current User",
                review_date = Sys.Date(), review_mode = input$review_mode, regulatory_score = NA_real_, financial_score = NA_real_,
                process_score = NA_real_, category_scores = "{}", stringsAsFactors = FALSE
            )

            app_state$saved_reviews <- save_review_to_parquet(review_record)


            showNotification("Item flagged and saved", type = "warning")

            # Add this line:
            filter_trigger(filter_trigger() + 1)
        }
    })

    observeEvent(input$review_mode, {
        if (!is.null(selected_row_data())) {
            reset_checkboxes(session, "checklist_", 50)
        }
    })

    # Summary outputs
    output$overall_performance_summary <- renderUI({
        completed_data <- get_all_completed_reviews()
        all_month_data <- monthly_filtered_data()
        current_month <- format(app_state$current_month_range$start, "%B")

        if (nrow(completed_data) == 0) {
            return(HTML(paste0("<p>No completed reviews available for ", current_month, ". Begin conducting reviews to generate performance metrics.</p>")))
        }

        current_score <- round(mean(completed_data$quality_score, na.rm = TRUE), 1)
        current_volume <- nrow(all_month_data)
        completed_count <- nrow(completed_data)
        completion_rate <- round((completed_count / current_volume) * 100, 1)

        summary_text <- paste0(
            "<p>", current_month, " oversight review has completed ", completed_count, " of ", current_volume,
            " items (", completion_rate, "% completion rate). Quality assessment averaged ", current_score, "% across completed reviews.</p>",
            "<p>Performance metrics are based on actual completed assessments. ",
            if (current_score >= 85) "Quality scores exceed target standards."
            else if (current_score >= 80) "Quality scores meet acceptable standards."
            else "Quality scores indicate need for process improvement.", "</p>"
        )
        HTML(summary_text)
    })

    output$current_status_summary <- renderUI({
        all_data <- monthly_filtered_data()
        if (nrow(all_data) == 0) return(HTML("<p>No data available for current month.</p>"))

        activity_breakdown <- all_data %>%
            group_by(activity_type) %>%
            summarise(total = n(), completed = sum(review_status == "Completed"), .groups = 'drop') %>%
            mutate(completion_rate = round((completed / total) * 100, 0),
                   status_text = paste0(gsub("_", " ", stringr::str_to_title(activity_type)), ": ", completed, "/", total, " (", completion_rate, "%)")) %>%
            arrange(desc(total))

        flagged_count <- nrow(all_data %>% filter(review_status == "Flagged"))
        in_progress_count <- nrow(all_data %>% filter(review_status == "In Progress"))

        activity_text <- paste(activity_breakdown$status_text, collapse = ", ")
        priority_activities <- activity_breakdown %>% filter(completion_rate < 75 & total >= 3) %>% pull(activity_type)

        summary_text <- paste0(
            "<p><strong>Activity Completion Status:</strong> ", activity_text, ".</p>",
            "<p>", if (flagged_count > 0) paste0(flagged_count, " items flagged for escalation. "),
            if (in_progress_count > 0) paste0(in_progress_count, " reviews in progress. "),
            if (length(priority_activities) > 0) paste0("<strong>Priority focus needed:</strong> ", paste(priority_activities, collapse = ", "), " (below 75% completion).")
            else "All activity types meeting completion targets.", "</p>"
        )
        HTML(summary_text)
    })

    output$risk_exceptions_summary <- renderUI({
        all_data <- monthly_filtered_data()
        completed_data <- get_all_completed_reviews()

        flagged_count <- nrow(all_data %>% filter(review_status == "Flagged"))
        high_dollar_count <- nrow(all_data %>% filter(dollar_risk == "High Dollar"))
        low_dollar_count <- nrow(all_data %>% filter(dollar_risk == "Low Dollar"))

        lowest_contracts <- completed_data %>%
            filter(!is.na(quality_score)) %>%
            arrange(quality_score) %>%
            head(3) %>%
            mutate(contract_summary = paste0(contract_id, " (", gsub("_", "", activity_type), "): ", round(quality_score, 1), "%"))

        summary_text <- paste0(
            "<p><strong>Risk Assessment:</strong> ",
            if (flagged_count > 0) paste0(flagged_count, " items flagged for supervisory review. ") else "No items require escalated review. ",
            if (high_dollar_count > 0 || low_dollar_count > 0) paste0("Dollar threshold analysis: ", high_dollar_count + low_dollar_count, " transactions (",
                                                                      high_dollar_count, " high-value, ", low_dollar_count, " low-value).") else "All transactions within standard thresholds.", "</p>",
            "<p><strong>Lowest-Scoring Contracts:</strong> ",
            if (nrow(lowest_contracts) > 0) paste0(paste(lowest_contracts$contract_summary, collapse = "; "), ". These contracts require immediate management attention.")
            else "No completed reviews available for risk scoring analysis.", "</p>"
        )
        HTML(summary_text)
    })

    output$financial_overview_summary <- renderUI({
        month_reviews <- app_state$saved_reviews %>%
            filter(cycle_date >= app_state$current_month_range$start & cycle_date <= app_state$current_month_range$end & review_status == "Completed")

        if (nrow(month_reviews) == 0) {
            return(HTML("<p><strong>Follow-Up Summary:</strong> No completed reviews available for follow-up analysis.</p>"))
        }

        reviews_with_followup <- month_reviews %>%
            filter(!is.na(follow_up_actions) & follow_up_actions != "")

        total_completed <- nrow(month_reviews)
        followup_count <- nrow(reviews_with_followup)
        followup_rate <- round((followup_count / total_completed) * 100, 1)

        # Categorize follow-up actions
        action_counts <- list(contact = 0, docs = 0, escalate = 0, followup = 0)

        if (followup_count > 0) {
            for (i in 1:nrow(reviews_with_followup)) {
                actions <- unlist(strsplit(reviews_with_followup$follow_up_actions[i], ", "))
                for (action in actions) {
                    if (action %in% names(action_counts)) {
                        action_counts[[action]] <- action_counts[[action]] + 1
                    }
                }
            }
        }

        # Activity types generating most follow-ups
        followup_by_activity <- reviews_with_followup %>%
            group_by(activity_type) %>%
            summarise(count = n(), .groups = 'drop') %>%
            arrange(desc(count))

        top_activity <- if (nrow(followup_by_activity) > 0) {
            paste0(gsub("_", " ", stringr::str_to_title(followup_by_activity$activity_type[1])),
                   " (", followup_by_activity$count[1], " items)")
        } else {
            "None"
        }

        # Build action breakdown text
        action_text <- ""
        if (action_counts$contact > 0) action_text <- paste0(action_text, action_counts$contact, " customer contacts, ")
        if (action_counts$docs > 0) action_text <- paste0(action_text, action_counts$docs, " documentation requests, ")
        if (action_counts$escalate > 0) action_text <- paste0(action_text, action_counts$escalate, " escalations, ")
        if (action_counts$followup > 0) action_text <- paste0(action_text, action_counts$followup, " follow-up meetings, ")

        action_text <- gsub(", $", "", action_text)
        if (action_text == "") action_text <- "No specific actions recorded"

        summary_text <- paste0(
            "<p><strong>Follow-Up Summary:</strong> ", followup_count, " of ", total_completed,
            " completed reviews (", followup_rate, "%) require follow-up actions.</p>",
            "<p><strong>Action Types:</strong> ", action_text, ".</p>",
            "<p><strong>Priority Items:</strong> ",
            if (action_counts$escalate > 0) paste0(action_counts$escalate, " items flagged for supervisory escalation. ") else "No items require escalation. ",
            "<strong>Top Source:</strong> ", top_activity, " generating most follow-ups.</p>"
        )
        HTML(summary_text)
    })

    # Risk monitoring outputs
    # Loop for quality score boxes (they share similar logic)
    quality_score_boxes <- c("avg_quality_score", "summary_overall_score")
    for(box_name in quality_score_boxes) {
        local({
            name <- box_name
            output[[name]] <- renderValueBox({
                completed_data <- get_all_completed_reviews()
                if (nrow(completed_data) == 0) {
                    avg_score <- "No Data"
                    color <- "blue"
                } else {
                    avg_score_num <- round(mean(completed_data$quality_score, na.rm = TRUE), 1)
                    avg_score <- paste0(avg_score_num, "%")
                    color <- if (avg_score_num >= 85) "green" else if (avg_score_num >= 80) "yellow" else "red"
                }
                subtitle <- if(name == "avg_quality_score") "Average Quality Score" else "Overall Quality Score"
                icon_name <- if(name == "avg_quality_score") "star" else "chart-line"
                valueBox(value = avg_score, subtitle = subtitle, icon = icon(icon_name), color = color)
            })
        })
    }

    # Simplified chart outputs
    output$quality_trends_chart <- renderPlotly({
        # Use get_historical_reviews() directly if no filters applied, otherwise use filtered data
        if (input$apply_risk_filters == 0) {
            filtered_data <- get_historical_reviews()
        } else {
            filtered_data <- risk_filtered_data()
        }

        if (nrow(filtered_data) == 0) {
            return(plot_ly() %>% add_text(x = 0.5, y = 0.5, text = "No data available for selected filters"))
        }

        trend_data <- filtered_data %>%
            mutate(cycle_month = floor_date(as.Date(cycle_date), "month")) %>%
            group_by(cycle_month) %>%
            summarise(
                quality_score = round(mean(quality_score, na.rm = TRUE), 1),
                review_count = n(),
                .groups = 'drop'
            ) %>%
            filter(!is.na(cycle_month) & !is.na(quality_score) & is.finite(quality_score)) %>%
            arrange(cycle_month)

        p <- ggplot(trend_data, aes(x = cycle_month, y = quality_score)) +
            geom_line(linewidth = 1.2, color = "#007bff") +
            geom_point(aes(text = paste("Month:", format(cycle_month, "%b %Y"),
                                        "<br>Score:", quality_score, "%",
                                        "<br>Reviews:", review_count)),
                       size = 3, color = "#007bff") +
            geom_hline(yintercept = 80, linetype = "dashed", color = "red", alpha = 0.7) +
            labs(x = "Month", y = "Quality Score (%)") +
            scale_x_date(date_labels = "%b %Y", date_breaks = "1 month") +
            scale_y_continuous(limits = c(0, 100)) +
            theme_minimal() +
            theme(axis.text.x = element_text(angle = 45, hjust = 1))

        ggplotly(p, tooltip = "text")
    })

    output$status_distribution <- renderPlotly({
        # Use current month data if no risk filters applied, otherwise use filtered data
        if (is.null(input$risk_month_filter) || length(input$risk_month_filter) == 0) {
            data <- monthly_filtered_data()
        } else {
            selected_months <- as.Date(input$risk_month_filter)
            data <- enriched_activity_data() %>%
                filter(floor_date(as.Date(cycle_date), "month") %in% selected_months)

            if (!is.null(input$risk_activity_filter) && !"all" %in% input$risk_activity_filter) {
                data <- data %>% filter(activity_type %in% input$risk_activity_filter)
            }
        }

        data <- data %>%
            filter(review_status %in% input$status_distribution_filter)

        status_data <- data %>%
            group_by(review_status) %>%
            summarise(count = n(), .groups = 'drop')

        if (nrow(status_data) == 0) {
            return(plot_ly() %>% add_text(x = 0.5, y = 0.5, text = "No status data available"))
        }

        p <- ggplot(status_data, aes(x = review_status, y = count, fill = review_status)) +
            geom_bar(stat = "identity", width = 0.6, alpha = 0.8) +
            geom_text(aes(label = count), vjust = -0.3, size = 3.5) +
            labs(x = "Status", y = "Count") +
            theme_minimal() +
            theme(legend.position = "none", axis.text.x = element_text(angle = 45, hjust = 1))

        ggplotly(p)
    })

    output$activity_breakdown <- renderPlotly({
        # Use current filtered data or all data based on risk filters
        if (is.null(input$risk_month_filter) || length(input$risk_month_filter) == 0) {
            data <- enriched_activity_data()
        } else {
            selected_months <- as.Date(input$risk_month_filter)
            data <- enriched_activity_data() %>%
                filter(floor_date(as.Date(cycle_date), "month") %in% selected_months)
        }

        # Apply activity filter
        if (!is.null(input$risk_activity_filter) && !"all" %in% input$risk_activity_filter) {
            data <- data %>% filter(activity_type %in% input$risk_activity_filter)
        }

        breakdown_data <- data %>%
            group_by(activity_type) %>%
            summarise(count = n(), .groups = 'drop') %>%
            mutate(
                activity_name = gsub("_", " ", stringr::str_to_title(activity_type)),
                percentage = round((count / sum(count)) * 100, 1)
            ) %>%
            arrange(desc(count))

        if (nrow(breakdown_data) == 0) {
            return(plot_ly() %>% add_text(x = 0.5, y = 0.5, text = "No breakdown data available"))
        }

        p <- ggplot(breakdown_data, aes(x = reorder(activity_name, count), y = count, fill = activity_name)) +
            geom_bar(stat = "identity", width = 0.7, alpha = 0.8) +
            geom_text(aes(label = paste0(count, " (", percentage, "%)")),
                      hjust = -0.1, size = 3) +
            coord_flip() +
            labs(x = "", y = "Count") +
            theme_minimal() +
            theme(legend.position = "none")

        ggplotly(p)
    })

    # Month choices observer for multi-period analysis
    get_historical_reviews <- reactive({
        req(app_state$saved_reviews)
        cutoff_date <- floor_date(Sys.Date() - months(12), "month")

        app_state$saved_reviews %>%
            filter(!is.na(quality_score) & !is.na(review_date)) %>%
            filter(as.Date(cycle_date) >= cutoff_date) %>%
            mutate(
                review_date = as.Date(review_date),
                cycle_date = as.Date(cycle_date),
                month_year = floor_date(cycle_date, "month")
            )
    })

    observe({
        historical_reviews <- get_historical_reviews()
        if (nrow(historical_reviews) > 0) {
            available_months <- historical_reviews %>%
                distinct(month_year) %>%
                arrange(desc(month_year)) %>%
                mutate(
                    month_label = format(month_year, "%B %Y"),
                    month_value = as.character(month_year)
                )

            if (nrow(available_months) > 0) {
                month_choices <- setNames(available_months$month_value, available_months$month_label)
                default_months <- head(available_months$month_value, 6) # Show last 6 months by default

                updateSelectInput(session, "risk_month_filter",
                                  choices = month_choices,
                                  selected = default_months)
            }
        }
    })

    output$multi_period_chart <- renderPlotly({
        filtered_data <- risk_filtered_data()

        if (nrow(filtered_data) == 0) {
            return(plot_ly() %>% add_text(x = 0.5, y = 0.5, text = "No data available for selected filters"))
        }

        chart_data <- filtered_data %>%
            mutate(
                month_label = format(month_year, "%b %Y"),
                activity_display = case_when(
                    activity_type == "transactions" ~ "Transactions",
                    activity_type == "disbursements" ~ "Disbursements",
                    activity_type == "claims" ~ "Claims",
                    activity_type == "automated_activity" ~ "Auto Activity",
                    activity_type == "policies" ~ "Policy Changes",
                    activity_type == "annuity_values" ~ "Annuity Values",
                    activity_type == "life_values" ~ "Life Values",
                    TRUE ~ activity_type
                )
            ) %>%
            group_by(month_label, activity_display, month_year) %>%
            summarise(
                avg_quality = round(mean(quality_score, na.rm = TRUE), 1),
                review_count = n(),
                .groups = 'drop'
            ) %>%
            arrange(month_year)

        if (nrow(chart_data) == 0) {
            return(plot_ly() %>% add_text(x = 0.5, y = 0.5, text = "No chart data available"))
        }

        p <- ggplot(chart_data, aes(x = month_label, y = avg_quality, fill = activity_display)) +
            geom_bar(stat = "identity", position = "dodge", alpha = 0.8, width = 0.7) +
            geom_text(aes(label = paste0(avg_quality, "%\n(", review_count, ")")),
                      position = position_dodge(width = 0.7),
                      vjust = -0.3, size = 2.8) +
            labs(x = "Month", y = "Average Quality Score (%)", fill = "Activity Type") +
            scale_y_continuous(limits = c(0, 105), breaks = seq(0, 100, 20)) +
            theme_minimal() +
            theme(
                axis.text.x = element_text(angle = 45, hjust = 1, size = 9),
                legend.position = "top",
                legend.title = element_text(size = 10),
                legend.text = element_text(size = 9)
            ) +
            scale_fill_brewer(type = "qual", palette = "Set2")

        ggplotly(p, tooltip = c("x", "y", "fill"))
    })

    # Activity performance table
    output$activity_performance_table <- DT::renderDataTable({
        completed_data <- get_all_completed_reviews()
        if (nrow(completed_data) == 0) {
            return(DT::datatable(data.frame(Message = "No completed reviews available"), rownames = FALSE))
        }

        activity_summary <- completed_data %>%
            group_by(activity_type) %>%
            summarise(
                `Contracts Reviewed` = n(),
                `Overall Score` = paste0(round(mean(quality_score, na.rm = TRUE), 1), "%"),
                `Pass Rate` = paste0(round(mean(quality_pass, na.rm = TRUE) * 100, 1), "%"),
                .groups = 'drop'
            ) %>%
            rename(`Activity Type` = activity_type)

        DT::datatable(activity_summary, options = list(pageLength = 10, scrollX = TRUE), rownames = FALSE)
    })

    # Review history table
    output$review_history_table <- DT::renderDataTable({
        if (nrow(app_state$saved_reviews) == 0) {
            return(DT::datatable(data.frame(Message = "No review history available"), rownames = FALSE))
        }

        activity_amounts <- enriched_activity_data() %>% select(contract_id, activity_type, original_id, amount)
        history_with_amounts <- app_state$saved_reviews %>%
            left_join(activity_amounts, by = c("contract_id", "activity_type", "original_id"))

        display_data <- history_with_amounts %>%
            select(`Contract ID` = contract_id, `Activity Type` = activity_type, `Review Date` = review_date,
                   `Amount` = amount, `Status` = review_status, `Quality Score` = quality_score, `Pass/Fail` = quality_pass, `Reviewed By` = reviewed_by, `Notes` = review_notes) %>%
            mutate(
                `Amount` = ifelse(is.na(`Amount`) | `Amount` == 0, "$0.00", dollar(`Amount`, accuracy = 0.01)),
                `Quality Score` = ifelse(is.na(`Quality Score`), "N/A", paste0(round(`Quality Score`, 1), "%")),
                `Pass/Fail` = ifelse(`Pass/Fail`, "PASS", "FAIL")
            ) %>%
            arrange(desc(`Review Date`))

        DT::datatable(display_data, options = list(pageLength = 25, scrollX = TRUE), rownames = FALSE, filter = 'top') %>%
            formatStyle("Pass/Fail", backgroundColor = styleEqual(c("PASS", "FAIL"), c("#d4edda", "#f8d7da")))
    })

    # Correspondence & Ad Hoc functionality
    output$correspondence_adhoc_dynamic_checklist <- renderUI({
        check_type <- input$correspondence_adhoc_check_type %||% "correspondence"
        checklist_data <- CHECKLISTS$correspondence_adhoc[[check_type]]

        if (is.null(checklist_data)) return(div("Select a check type"))

        generate_checklist_ui(checklist_data, equal_category_weights(checklist_data), "correspondence_adhoc_checklist_")
    })

    correspondence_adhoc_score <- reactive({
        # Score the checklist that is on screen. Scoring CHECKLISTS$correspondence_adhoc as a
        # whole always returned 0, because it nests one level deeper than the other activities.
        check_type <- input$correspondence_adhoc_check_type %||% "correspondence"
        checklist_data <- CHECKLISTS$correspondence_adhoc[[check_type]]
        calculate_unified_score("correspondence_adhoc_checklist_", "correspondence_adhoc", input,
                                checklist_data = checklist_data,
                                weights = equal_category_weights(checklist_data))
    })

    output$correspondence_adhoc_score_display <- renderText({
        score_data <- correspondence_adhoc_score()
        status <- if (score_data$pass) "PASS" else "FAIL"

        category_text <- ""
        if (length(score_data$category_details) > 0) {
            for (category in names(score_data$category_details)) {
                details <- score_data$category_details[[category]]
                weighted_score <- round(score_data$category_scores[[category]], 1)
                category_text <- paste0(category_text, stringr::str_to_title(category), ": ",
                                        details$checked, "/", details$total, " (", details$percentage, "%) = ", weighted_score, " pts\n")
            }
        }

        paste("Overall Score:", score_data$score, "%\nStatus:", status, "\n\nCategory Breakdown:\n", category_text)
    })

    observeEvent(input$save_correspondence_adhoc, {
        req(input$correspondence_adhoc_contract_id, input$correspondence_adhoc_check_type)
        score_data <- correspondence_adhoc_score()

        review_record <- data.frame(
            contract_id = input$correspondence_adhoc_contract_id, activity_type = "correspondence_adhoc",
            original_id = paste("correspondence_adhoc", input$correspondence_adhoc_check_type, format(Sys.time(), "%Y%m%d_%H%M%S"), sep = "_"),
            cycle_date = Sys.Date(), review_status = input$correspondence_adhoc_status, quality_score = score_data$score,
            checklist_completed = score_data$checked, checklist_total = score_data$total, quality_pass = score_data$pass,
            review_notes = paste0("Check Type: ", input$correspondence_adhoc_check_type, " | ", input$correspondence_adhoc_notes),
            follow_up_actions = "", reviewed_by = input$correspondence_adhoc_reviewer, review_date = Sys.Date(),
            review_mode = "correspondence_adhoc", regulatory_score = NA, financial_score = NA, process_score = NA,
            category_scores = paste(names(score_data$category_scores), unlist(score_data$category_scores), sep = ":", collapse = ";"),
            stringsAsFactors = FALSE
        )

        app_state$saved_reviews <- save_review_to_parquet(review_record)

        showNotification("Correspondence & Ad Hoc review saved successfully!", type = "message")

        # Reset form
        form_resets <- list(
            correspondence_adhoc_contract_id = "",
            correspondence_adhoc_notes = ""
        )
        for(input_id in names(form_resets)) {
            if(grepl("notes", input_id)) {
                updateTextAreaInput(session, input_id, value = form_resets[[input_id]])
            } else {
                updateTextInput(session, input_id, value = form_resets[[input_id]])
            }
        }
        reset_checkboxes(session, "correspondence_adhoc_checklist_", 20)
    })


    output$correspondence_adhoc_review_table <- DT::renderDataTable({
        correspondence_reviews <- app_state$saved_reviews %>% filter(activity_type == "correspondence_adhoc")

        if (nrow(correspondence_reviews) == 0) {
            return(DT::datatable(data.frame(Message = "No correspondence & ad hoc reviews recorded"), rownames = FALSE))
        }

        display_data <- correspondence_reviews %>%
            mutate(
                check_type = case_when(
                    grepl("Check Type: correspondence", review_notes) ~ "Correspondence",
                    grepl("Check Type: adhoc", review_notes) ~ "Ad Hoc Review",
                    grepl("Check Type: other", review_notes) ~ "Other",
                    TRUE ~ "Unknown"
                ),
                notes_cleaned = gsub("^Check Type: [^|]+ \\| ", "", review_notes)
            ) %>%
            select(`Contract ID` = contract_id, `Check Type` = check_type, `Review Date` = review_date,
                   `Quality Score` = quality_score, `Status` = review_status, `Pass/Fail` = quality_pass,
                   `Reviewed By` = reviewed_by, `Notes` = notes_cleaned) %>%
            mutate(`Quality Score` = paste0(round(`Quality Score`, 1), "%"),
                   `Pass/Fail` = ifelse(`Pass/Fail`, "PASS", "FAIL")) %>%
            arrange(desc(`Review Date`))

        DT::datatable(display_data, options = list(pageLength = 25, scrollX = TRUE), rownames = FALSE) %>%
            formatStyle("Pass/Fail", backgroundColor = styleEqual(c("PASS", "FAIL"), c("#d4edda", "#f8d7da")))
    })
}

# Launch application
shinyApp(ui = ui, server = server)
