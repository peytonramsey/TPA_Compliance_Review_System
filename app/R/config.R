# Configuration, review checklists, category weights and business-rule validators.
# Shiny sources every file in app/R/ before app.R.

# =============================================================================
# CONFIGURATION
# =============================================================================

CONFIG <- list(
    parquet_path = Sys.getenv("PARQUET_PATH", "reviews_data.parquet"),
    correspondence_adhoc_parquet = "correspondence_adhoc_reviews.parquet",
    data_file = Sys.getenv("DATA_FILE", "insurance_data.RData"),
    timestamp_file = "last_update.txt",
    default_high_threshold = as.numeric(Sys.getenv("HIGH_THRESHOLD", "100000")),
    default_low_threshold = as.numeric(Sys.getenv("LOW_THRESHOLD", "100")),
    default_checklist_total = 6,
    quality_pass_threshold = 80,
    data_refresh_hours = 24
)

CHOICES <- list(
    activity = c("All" = "all", "Transactions" = "transactions", "Disbursements" = "disbursements",
                 "Claims" = "claims", "Automated Activity" = "automated_activity", "Policy Changes" = "policies",
                 "Annuity Values" = "annuity_values", "Life Values" = "life_values"),
    company = c("All" = "all", "Demo Life and Annuity Company" = "Demo Life and Annuity Company",
                "Demo Life Insurance Company" = "Demo Life Insurance Company", "Demo Variable Insurance Company" = "Demo Variable Insurance Company"),
    status = c("All" = "all", "Pending Review" = "Pending Review", "In Progress" = "In Progress", "Completed" = "Completed", "Flagged" = "Flagged")
)

# Consolidated checklist data
CHECKLISTS <- list(
    transactions = list(
        transaction_validation = c(
            "Verify transaction type, status, and date accuracy",
            "Confirm account codes and sequence linkage",
            "Review exchange requests and reconciliation"
        ),
        premium_loan_processing = c(
            "Verify funds applied to correct policy/amount/date",
            "Confirm loan processing and repayment accuracy",
            "Validate planned vs unplanned premium designation"
        ),
        tax_compliance = c(
            "Verify Tax reporting codes and Roth conversion setup",
            "Validate distribution codes and cost basis updates"
        )
    ),
    disbursements = list(
        authorization_verification = c(
            "Verify all required signatures and documentation",
            "Confirm original Documentation/Notary for amounts with Dollar Risk",
            "Check high dollar review completion"
        ),
        distribution_processing = c(
            "Verify correct distribution code assignment",
            "Confirm ACH information and ACH validation",
            "Validate address verification requirements"
        ),
        amount_verification = c(
            "Verify gross vs net amount calculations",
            "Confirm tax withholding and surrender charges",
            "Validate linked transaction accuracy"
        )
    ),
    claims = list(
        death_verification = c("Verify Contract Number & owner/insured/annuitant",
                               "Death certificate verification (verify DOD, DOB, & SS)", "Proofs in good order"
        ),
        beneficiary_payment = c("Verify beneficiary & check for assignments",
                                "Verify State interest rate and int end date for payment"
        ),
        regulatory_compliance = c("Check/Compliance tracking (verify setup & accounting - affirmative states)"
        )
    ),
    automated_activity = list(
        setup_configuration = c(
            "Verify systematic withdrawal/RMD setup on systems",
            "Confirm caSystem platformulation type and withholding amounts",
            "Check activity type, frequency, and dates"
        ),
        rmd_configuration = c(
            "Verify year of first payment date matches first payment year",
            "Confirm caSystem platformulation type and withholding amounts",
            "Validate mode and disbursement type settings",
            "Check RMD setup on RMD configuration screen and System scheduled transactions"
        ),
        processing_verification = c(
            "Review next transaction date accuracy",
            "Confirm activity status and regulatory compliance",
            "Validate ACH validation info requirements (GIACT for ACH disbursements)",
            "Check Tax reporting codes tax reporting verification (DC on F6)"
        )
    ),
    policies = list(
        application_forms = c(
            "Verify form completion and required signatures",
            "Confirm proper filing and state-specific requirements",
            "Ensure conversion type and quote provision accuracy"
        ),
        quote_demographics = c(
            "Match submitted amount with conversion quote",
            "Verify face amount, age, rate class, gender, and owner/insured alignment",
            "Validate modal premium, rider additions, and waiver activation"
        ),
        illustration_changes = c(
            "Confirm correct rate and illustration matches transaction",
            "Verify policy numbers, ages, and date consistency",
            "Check death benefit options and proper forms usage"
        )
    ),
    annuity_values = list(
        annuitization_processing = c(
            "Verify annuitization input/kept in System platform using original policy number",
            "Confirm annuitization transaction has been processed",
            "Validate information input properly in Annuitization Tab (Option/Dates/Mode/Amount)",
            "Check Traditional ONLY template completion (all information)"
        ),
        value_calculations = c(
            "Verify annuity cash value accuracy and calculations",
            "Confirm surrender charge calculations and penalty-free amounts",
            "Validate premium amounts and fund allocations",
            "Check guaranteed benefit amounts and death benefit processing"
        ),
        maturity_processing = c(
            "Determine if request is maturity date extension",
            "Verify date extension processing if applicable",
            "Confirm maturity processing procedures",
            "Review withdrawal amounts YTD/ITD tracking"
        )
    ),
    life_values = list(
        coverage_verification = c(
            "Verify face amount accuracy and additional coverages",
            "Confirm death benefit amount calculations",
            "Check life insurance cash value calculations",
            "Validate conversion type and quote provisions"
        ),
        premium_cash_value = c(
            "Verify premium payment accuracy and modal amounts",
            "Confirm loan processing and repayment accuracy",
            "Check rider additions and waiver of premium activation",
            "Validate policy dates and issue date consistency"
        ),
        policy_compliance = c(
            "Verify rate class, gender, and age verification",
            "Confirm ownership and beneficiary designations",
            "Check state-specific requirements compliance",
            "Validate policy number and insured information accuracy"
        )
    ),
    titles = list(
        universal_requirements = c("Verify form completion and proper signatures/dating",
                                   "Confirm receipt of all required documentation",
                                   "Update system per guidelines"
        ),
        beneficiary_owner_changes = c("Confirm beneficiary roles and percentages (100%)",
                                      "Verify correct spelling and designations",
                                      "Check state-specific execution requirements",
                                      "Ensure confirmation letters sent"
        ),
        poa_legal_changes = c("Identify correct authorized parties",
                              "Verify POA signed, notarized, and documentation complete",
                              "Handle court documents per guidelines"
        ),
        claims_follow_up = c("Complete Incomplete correspondence and 30-day follow-up",
                             "Verify signature requirements and disability guidelines"
        )
    ),
    correspondence_adhoc = list(
        correspondence = list(
            documentation_review = c(
                "Verify all required correspondence received",
                "Confirm customer request is clear and complete",
                "Check for proper authorization signatures"
            ),
            processing_validation = c(
                "Validate correspondence processed per guidelines",
                "Confirm system updates completed correctly",
                "Verify outgoing response sent to customer"
            )
        ),
        adhoc = list(
            special_requests = c(
                "Verify freelook or stop pay requests processed correctly",
                "Confirm exception handling and supervisory approval",
                "Check reissue processing for returned payments"
            ),
            transfer_processing = c(
                "Verify outgoing transfer requirements (State regulation compliance if applicable)",
                "Confirm all signatures and documentation complete",
                "Validate tax implications and cost basis coordination"
            )
        ),
        other = list(
            general_review = c(
                "Verify request type and processing requirements",
                "Confirm all documentation and authorizations complete",
                "Check system updates and customer communication"
            )
        )
    )
)

CATEGORY_WEIGHTS <- list(
    transactions = list(transaction_validation = 38, premium_loan_processing = 38, tax_compliance = 24),
    disbursements = list(authorization_verification = 34, distribution_processing = 33, amount_verification = 33),
    claims = list(death_verification = 50, beneficiary_payment = 33, regulatory_compliance = 17),
    automated_activity = list(setup_configuration = 27, rmd_configuration = 37, processing_verification = 36),
    policies = list(application_forms = 34, quote_demographics = 33, illustration_changes = 33),
    annuity_values = list(annuitization_processing = 34, value_calculations = 33, maturity_processing = 33),
    life_values = list(coverage_verification = 34, premium_cash_value = 33, policy_compliance = 33),
    titles = list(universal_requirements = 25, beneficiary_owner_changes = 33, poa_legal_changes = 25, claims_follow_up = 17),
    correspondence_adhoc = list(outgoing_transfers = 25, tax_corrections = 25, special_requests = 20, representative_changes = 15, policy_restrictions = 15)
)

CATEGORY_DISPLAY_NAMES <- list(
    transactions = c("Transaction Validation" = "transaction_validation", "Premium & Loan Processing" = "premium_loan_processing", "Tax Compliance" = "tax_compliance"),
    disbursements = c("Authorization Verification" = "authorization_verification", "Distribution Processing" = "distribution_processing", "Amount Verification" = "amount_verification"),
    claims = c("Death Verification" = "death_verification", "Beneficiary Payment" = "beneficiary_payment", "Regulatory Compliance" = "regulatory_compliance"),
    automated_activity = c("Setup & Configuration" = "setup_configuration", "RMD Configuration" = "rmd_configuration", "Processing Verification" = "processing_verification"),
    policies = c("Application & Forms" = "application_forms", "Quote & Demographics" = "quote_demographics", "Illustration & Changes" = "illustration_changes"),
    annuity_values = c("Annuitization Processing" = "annuitization_processing", "Value calculations" = "value_calculations", "Maturity Processing" = "maturity_processing"),
    life_values = c("Coverage Verification" = "coverage_verification", "Premium & Cash Value" = "premium_cash_value", "Policy Compliance" = "policy_compliance"),
    titles = c("Universal Requirements" = "universal_requirements", "Beneficiary & Owner Changes" = "beneficiary_owner_changes", "POA & Legal Changes" = "poa_legal_changes", "Claims & Follow-up" = "claims_follow_up"),
    correspondence_adhoc = c("Outgoing Transfers" = "outgoing_transfers", "Tax Corrections" = "tax_corrections", "Special Requests" = "special_requests", "Representative Changes" = "representative_changes", "Policy Restrictions" = "policy_restrictions")
)

# Define column types for consistent formatting
COLUMN_FORMATS <- list(
    monetary = c(
        "Transaction_Total_Dollar_Amount", "Transaction_Total_Fund_Dollar_Amt", "Transaction_Fund_Transaction_Amount",
        "Disbursement_Gross_Amount", "Disbursement_Net_Amount", "Disbursement_Federal_Tax_Withheld", "Disbursement_State_Tax_Withheld",
        "Claims_Benefit_Amount", "Claims_Death_Benefit_Amount", "Claims_Premium_Refund_Amount", "Claims_Premium_Past_Due_Amount", "Claims_Rider_Amount",
        "Activity_Amount", "Policy_Billing_Amount",
        "Life_Surrender_Charge", "Life_Net_Cash_Value", "Life_Death_Benefit_Amount", "Life_Net_Amount_At_Risk",
        "Life_Inception_To_Date_Premiums", "Life_Current_YTD_Premiums", "Life_YTD_Premiums_Since_Last_Anniversary",
        "Life_Initial_Premiums", "Life_Current_YTD_Withdrawals", "Life_YTD_Withdrawals_Since_Contract_Anniversary",
        "Life_Inception_To_Date_Withdrawals", "Life_Face_Amount", "Life_Primary_Face_Amount", "Life_ADB_Face_Amount", "Life_Annual_Premium",
        "Annuity_Surrender_Charge", "Annuity_Net_Cash_Value", "Annuity_Death_Benefit_Amount", "Annuity_Total_Premiums",
        "Annuity_Current_YTD_Withdrawals", "Annuity_Prior_YTD_Withdrawals", "Annuity_Total_Withdrawals",
        "Annuity_Death_Benefit_Ratchet", "Annuity_YTD_Free_Withdrawals", "Annuity_Guaranteed_Min_Income",
        "Annuity_Guaranteed_Min_Death_Benefit", "Annuity_Guaranteed_Withdrawal_Benefit", "Annuity_Market_Value_Adjustment",
        "Annuity_Guaranteed_Surrender_Value"
    ),
    percentage = c("Transaction_Interest_Rate", "Disbursement_Allocation_Percent", "Role_Allocation_Percent"),
    basis_points = c("Transaction_UV_Basis_Points")
)

# Business rule validators
is_valid_value <- function(value, field_type = "default") {
    if (is.na(value) || is.null(value) || value == "") return(FALSE)

    switch(field_type,
           "date" = value != "2999-12-31",
           "relationship" = value != -999,
           "gender" = value != "unk",
           TRUE
    )
}

get_display_name <- function(first_name, legal_name, name_type) {
    if (!is_valid_value(first_name) && is_valid_value(legal_name)) {
        return(legal_name) # Company/org name
    } else if (is_valid_value(first_name) && is_valid_value(legal_name)) {
        return(paste(first_name, legal_name)) # Person name
    }
    return(NA)
}

is_agent_role <- function(role_type) {
    ifelse(is.na(role_type) | is.null(role_type) | role_type == "",
           FALSE,
           tolower(role_type) %in% c("serv rep", "comm rep"))
}
