# TPA Compliance Review System

**ETL pipeline, weighted scoring engine and R Shiny dashboard that replaced manual, Excel-based quality review of third-party administrators at Nassau Financial Group, cutting manual review time by 75%.**

[![CI](https://github.com/peytonramsey/TPA_Compliance_Review_System/actions/workflows/ci.yml/badge.svg)](https://github.com/peytonramsey/TPA_Compliance_Review_System/actions/workflows/ci.yml)
![R](https://img.shields.io/badge/R-%E2%89%A54.4-276DC3)
![Shiny](https://img.shields.io/badge/Shiny-dashboard-blue)
![Status](https://img.shields.io/badge/status-deployed%20to%20production%20(2025)-green)

Data Engineer Intern, sole developer · Summer 2025 · deployed to a 30-person compliance team

![Insurance Oversight dashboard: six KPI tiles (250 total contracts, 250 pending review, 0 completed, 0 in progress, 0 flagged, 125 dollar-risk items) above an "Items Requiring Review - August 2025" table with contract ID, activity type, cycle date, amount, a red-highlighted High Dollar flag and review status; monthly filters in the left sidebar](docs/figures/dashboard.png)

*The dashboard running on synthetic demo data. No production data is shown or included.*

## The problem

Nassau Financial Group outsources policy administration to third-party administrators (TPAs)
and is responsible for overseeing their work. Before this project, analysts hand-picked
policies to review, even though thousands of new policies arrive each month. Each review was
done manually in Excel across seven activity types. There was no consistent scoring method
and no historical record of TPA performance. What "quality" meant for a disbursement review
differed from what it meant for a claims review, and neither had been formally defined.

## Key results

These are outcomes of the production deployment. They can't be reproduced from this repo,
which holds anonymized code and no data.

| | |
|---|---|
| **75%** | reduction in manual review time |
| **120K+** | insurance policies in scope, across 7 data warehouse tables |
| **30** | compliance analysts using the dashboard |
| **50+** | stakeholders presented to, including the C-suite |
| **8** | review types, each with its own weighted checklist and an 80% pass threshold |

## Data

- **Source:** seven tables in the company's AWS enterprise data warehouse (transactions,
  automated activity, policy, disbursements, claims, annuity values, life values) plus
  roles, names and agent tables for the people on each contract.
- **Not included:** the data is proprietary. The code is anonymized: the schema
  (`insurance_data`), the database connector (`AwsCloud`, `demo_db`) and the company names in
  the dashboard's filters are placeholders. The screenshot above uses synthetic data.

## Approach

```mermaid
flowchart TD
    subgraph EDW["AWS data warehouse"]
        T[transactions · automated activity · policy<br/>disbursements · claims · annuity · life]
        R[roles · names · agents]
    end
    T --> S[Stratified sample<br/>50 contracts / month / activity type<br/>rolling 1-month lookback]
    S --> L[Contract-party lookup<br/>latest record per person and agent]
    R --> L
    L --> J[Join each activity table<br/>to contract parties, with dedup guards]
    S --> J
    J --> P[(8 Parquet files<br/>+ .RData for the app)]
    P --> D[Shiny dashboard]
    D --> K[KPIs and items requiring review]
    D --> Q[Weighted checklist review<br/>score out of 100, pass at 80]
    D --> F[Dollar-risk flags<br/>high ≥ $100K · low ≤ $100]
    Q --> H[(Review history<br/>Parquet audit trail)]
```

**ETL** ([`etl/processing_data.Rmd`](etl/processing_data.Rmd)). The seven tables sit at
different grains: some are contract-level, some participant-level, so naive joins multiply
rows. Every join has an explicit deduplication guard. Several records can exist per contract
per cycle, so the pipeline keeps the latest by `cycle_date` instead of trusting the data to be
clean. The output is eight Parquet files, so the dashboard loads quickly without a live
database connection during review sessions.

**Dashboard** ([`app/`](app/)). Six tabs: Dashboard, Contract Details, Risk Monitoring,
Executive Summary, Review History, and Correspondence & Ad Hoc.
- **Weighted checklist scoring** ([`app/R/config.R`](app/R/config.R), and
  `calculate_unified_score` in [`app/R/helpers.R`](app/R/helpers.R)). Each review type has
  3-4 weighted categories. A review's score is the weighted share of items checked, and 80 or
  above passes. Scores are color-coded (green ≥85, yellow ≥80, red <80) so an analyst can read
  a review's status at a glance.
- **Risk monitoring.** Items at or above $100K, or positive and at or below $100, are flagged
  automatically. The thresholds are adjustable in the sidebar.
- **Executive summary.** Completion rate, average quality score and completion status by
  activity type for the current month, written so executives can read it without opening
  individual contracts.
- **Follow-up tracking and audit trail.** Analysts can mark a contract to contact the customer,
  request documentation, escalate to a supervisor or schedule a follow-up. Every saved review is
  appended to a Parquet review history.

![Stacked bars showing the checklist categories and weights for each of 8 review types; for example Transactions is Transaction Validation 38%, Premium & Loan Processing 38%, Tax Compliance 24%, and Claims is Death Verification 50%, Beneficiary Payment 33%, Regulatory Compliance 17%; a dashed line marks the 80% pass threshold](docs/figures/scoring_weights.png)

## Evaluation

The data and warehouse aren't available outside the company, so the repo's tests cover what
can be checked without them ([`tests/run_tests.R`](tests/run_tests.R): base R, 64 checks, run
in CI):

- Every R file and every ETL chunk parses.
- Each review type's category weights sum to 100 and cover every checklist category.
- Scoring: all items checked gives 100 and passes, none gives 0 and fails, and partial cases
  land on the right side of 80. For example, a transactions review with its first two
  categories complete scores 76 and fails.
- Dollar-risk tiers at and around the $100K and $100 thresholds.
- Business-rule validators (placeholder dates, relationship codes, display names, agent roles).

These tests turned up a bug, now fixed: the **Correspondence & Ad Hoc** review always scored 0,
even with every box checked. Its checklists are nested one level deeper than the other review
types, so the scoring function found no matching weights. It now scores the checklist shown on
the form, with the same equal category weights the form displays.

## How to run

```bash
make test      # syntax check + scoring tests (base R only)
make figures   # rebuild docs/figures/scoring_weights.png from the app config
make deps      # install the dashboard's R packages
make run       # start the dashboard on :3838
make etl       # run the ETL (needs the internal warehouse)
```

The ETL needs the internal data warehouse, the internal `AwsCloud` connector and a
`~/.creds.R` file, so it can't run outside the company. It writes eight Parquet files and an
`insurance_data.RData` bundle. Point the dashboard at that bundle with `DATA_FILE`:

```bash
DATA_FILE=/path/to/insurance_data.RData make run
```

## Repository structure

```
etl/processing_data.Rmd   ETL: sampling, contract-party lookup, joins, Parquet + .RData output
app/app.R                 Shiny UI and server
app/R/config.R            Thresholds, checklists, category weights, business-rule validators
app/R/helpers.R           Data loading, dollar-risk flags, scoring engine, review persistence
tests/run_tests.R         Syntax check + scoring-engine unit tests (base R)
scripts/make_figures.R    Builds the scoring-weights figure from app/R/config.R
docs/figures/             README images
DESCRIPTION               R package dependencies
Makefile                  test / figures / deps / run / etl
```

## Future work

- Push the date and contract filters into the warehouse query, before `collect()`. Today
  each table is pulled in full and filtered in R.
- Read the Parquet files directly in the dashboard instead of the `.RData` bundle.
- Add `shinytest2` end-to-end tests and an `renv` lockfile, and ship a synthetic demo dataset
  so the dashboard runs outside the company.
- Give Correspondence & Ad Hoc business-defined category weights like the other review types;
  it currently weights its categories equally.

## Lessons learned

The biggest thing I took from this project has nothing to do with R or Shiny. The technical
work is only as good as your understanding of what the people using it actually need, and that
understanding doesn't come from a single kickoff meeting. I met weekly with the operations team
member responsible for each activity type, and every conversation changed something about the
scoring logic, the dashboard layout or the edge cases to handle. I checked every field mapping
and business rule with the data team before building it into the pipeline. If I had built in
isolation and handed it over at the end, it would have been technically correct and
practically useless.

Presenting to 50+ stakeholders was a different challenge. The operations team knew the system
because they helped build it; the C-suite didn't, and wasn't going to sit through a walkthrough
of the ETL pipeline. That forced me to think about what mattered at each level of the
organization, and how to tell the same project differently depending on who was in the room.
At the end I wrote a handoff report and commented the codebase so the team could maintain it
without me.

## Author

**Peyton Ramsey**: [GitHub @peytonramsey](https://github.com/peytonramsey)
