# Unit tests for the scoring engine and business rules. Base R only (R >= 4.4 for %||%):
# no packages, data or database needed. Run from the repo root:
#   Rscript tests/run_tests.R

failures <- 0
check <- function(desc, ok) {
    if (isTRUE(ok)) {
        cat("PASS ", desc, "\n")
    } else {
        cat("FAIL ", desc, "\n")
        failures <<- failures + 1
    }
}

# --- Syntax check: every R file and every R chunk in the ETL parses ------------------
for (f in c("app/app.R", list.files("app/R", full.names = TRUE), "scripts/make_figures.R")) {
    check(paste("parses:", f), !inherits(try(parse(f), silent = TRUE), "try-error"))
}
rmd <- readLines("etl/processing_data.Rmd")
starts <- grep("^```\\{r", rmd)
ends <- grep("^```\\s*$", rmd)
for (s in starts) {
    e <- min(ends[ends > s])
    chunk <- paste(rmd[(s + 1):(e - 1)], collapse = "\n")
    check(paste("parses: ETL chunk", sub("^```\\{r ?", "", sub("\\}$", "", rmd[s]))),
          !inherits(try(parse(text = chunk), silent = TRUE), "try-error"))
}

# --- Load configuration and helpers (definitions only) -------------------------------
for (f in list.files("app/R", full.names = TRUE)) source(f)

tick <- function(prefix, n_checked) {
    setNames(as.list(seq_len(40) <= n_checked), paste0(prefix, seq_len(40)))
}

# --- Configuration -------------------------------------------------------------------
check("pass threshold is 80", CONFIG$quality_pass_threshold == 80)
check("high/low dollar defaults are $100,000 / $100",
      CONFIG$default_high_threshold == 100000 && CONFIG$default_low_threshold == 100)

scored <- setdiff(names(CHECKLISTS), "correspondence_adhoc")
check("8 activity checklists (7 activity types + titles) plus correspondence/ad hoc",
      length(scored) == 8 && "correspondence_adhoc" %in% names(CHECKLISTS))
for (a in scored) {
    w <- CATEGORY_WEIGHTS[[a]]
    check(paste0(a, ": weights sum to 100"), sum(unlist(w)) == 100)
    check(paste0(a, ": every checklist category has a weight"),
          setequal(names(CHECKLISTS[[a]]), names(w)))
}

# --- Scoring engine ------------------------------------------------------------------
for (a in scored) {
    n_items <- sum(lengths(CHECKLISTS[[a]]))
    full <- calculate_unified_score("x", a, tick("x", n_items))
    none <- calculate_unified_score("x", a, tick("x", 0))
    check(paste0(a, ": all items checked scores 100 and passes"), full$score == 100 && full$pass)
    check(paste0(a, ": nothing checked scores 0 and fails"), none$score == 0 && !none$pass)
}

# Transactions: categories are 3/3/2 items weighted 38/38/24.
r <- calculate_unified_score("x", "transactions", tick("x", 6))
check("transactions: first two categories complete = 76 (fails at 80% threshold)",
      r$score == 76 && !r$pass)
r <- calculate_unified_score("x", "transactions", tick("x", 7))
check("transactions: plus one tax item = 88 (passes)", r$score == 88 && r$pass)

# Correspondence & Ad Hoc: score the selected check type with the weights the form shows.
for (ct in names(CHECKLISTS$correspondence_adhoc)) {
    cl <- CHECKLISTS$correspondence_adhoc[[ct]]
    w <- equal_category_weights(cl)
    full <- calculate_unified_score("x", "correspondence_adhoc", tick("x", sum(lengths(cl))),
                                    checklist_data = cl, weights = w)
    check(paste0("correspondence/", ct, ": all items checked scores 100"), full$score == 100 && full$pass)
}

# --- Dollar-risk tiers ---------------------------------------------------------------
tiers <- classify_dollar_risk(c(150000, 100000, 99999, 100, 50, 0, -20, NA), 100000, 100)
check("dollar risk tiers",
      identical(tiers, c("High Dollar", "High Dollar", "Normal", "Low Dollar", "Low Dollar",
                         "Normal", "Normal", "Normal")))

# --- Validators ----------------------------------------------------------------------
check("placeholder date 2999-12-31 is invalid", !is_valid_value("2999-12-31", "date"))
check("relationship code -999 is invalid", !is_valid_value(-999, "relationship"))
check("blank and NA are invalid", !is_valid_value("") && !is_valid_value(NA))
check("person name joins first + legal name", get_display_name("Jane", "Doe", "P") == "Jane Doe")
check("organization uses legal name", get_display_name(NA, "Acme Agency", "C") == "Acme Agency")
check("agent roles are serv rep / comm rep",
      identical(is_agent_role(c("Serv Rep", "comm rep", "Owner", "")), c(TRUE, TRUE, FALSE, FALSE)))

cat("\n", if (failures == 0) "All tests passed." else paste(failures, "test(s) failed."), "\n")
quit(status = if (failures == 0) 0 else 1)
