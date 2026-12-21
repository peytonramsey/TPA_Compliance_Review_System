# Build docs/figures/scoring_weights.png from the dashboard's own configuration
# (app/R/config.R). Base R graphics only. Run from the repo root:
#   Rscript scripts/make_figures.R

source("app/R/config.R")

activities <- c(transactions = "Transactions", disbursements = "Disbursements", claims = "Claims",
                automated_activity = "Automated Activity", policies = "Policy Changes",
                annuity_values = "Annuity Values", life_values = "Life Values",
                titles = "Titles & Ownership")
activities <- rev(activities)  # top-to-bottom reading order

TEXT <- "#191919"
MUTED <- "#666666"
FILLS <- c("#257de0", "#7fb2ec")  # one hue, alternating tints so segments read apart

dir.create("docs/figures", recursive = TRUE, showWarnings = FALSE)
png("docs/figures/scoring_weights.png", width = 2400, height = 1300, res = 200)
par(mar = c(3.2, 10.5, 2.2, 1), oma = c(0, 0, 3.4, 0), family = "sans")
plot(NA, xlim = c(0, 100), ylim = c(0.4, length(activities) + 0.6), axes = FALSE, xlab = "", ylab = "")
abline(v = seq(0, 100, 20), col = "#e6e6e6", lwd = 1)
abline(v = 80, col = TEXT, lty = 2, lwd = 1.5)  # drawn first so it shows only between bars
text(80, length(activities) + 0.55, "80% pass threshold", col = TEXT, cex = 0.7, pos = 4, offset = 0.3)

for (i in seq_along(activities)) {
    key <- names(activities)[i]
    w <- unlist(CATEGORY_WEIGHTS[[key]])
    labels <- names(CATEGORY_DISPLAY_NAMES[[key]])[match(names(w), CATEGORY_DISPLAY_NAMES[[key]])]
    left <- c(0, head(cumsum(w), -1))
    for (j in seq_along(w)) {
        rect(left[j], i - 0.32, left[j] + w[j], i + 0.32, col = FILLS[(j - 1) %% 2 + 1],
             border = "white", lwd = 3)
        txt <- paste0(labels[j], " ", w[j], "%")
        cex <- 0.62
        if (strwidth(txt, cex = cex) > w[j] - 1.5) txt <- paste0(w[j], "%")
        text(left[j] + w[j] / 2, i, txt, col = if (j %% 2 == 1) "white" else TEXT, cex = cex)
    }
}
axis(2, at = seq_along(activities), labels = activities, las = 1, tick = FALSE, col.axis = TEXT,
     cex.axis = 0.85)
axis(1, at = seq(0, 100, 20), labels = paste0(seq(0, 100, 20), "%"), tick = FALSE, col.axis = MUTED,
     cex.axis = 0.75, line = -0.8)
mtext("Scoring engine: each review is a weighted checklist; 80% to pass", side = 3, line = 1.6, outer = TRUE,
      adj = 0.01, font = 2, cex = 1.15, col = TEXT)
mtext("Share of the 100-point quality score by checklist category, from app/R/config.R.",
      side = 3, line = 0.3, outer = TRUE, adj = 0.01, cex = 0.75, col = MUTED)
invisible(dev.off())
cat("Wrote docs/figures/scoring_weights.png\n")
