# =============================================================================
# India Working Capital Analysis (FY2024-FY2026)
# 18 listed Indian companies across 6 sectors
# Data source: Yahoo Finance (yahoofinancer package + fundamentals endpoint)
#
# HOW TO RUN: open this file in RStudio, set the working directory to the
# repository folder (Session > Set Working Directory > To Source File Location),
# then click "Source". Outputs go to /data, /results and /figures.
# =============================================================================

# ---- 1. Packages ------------------------------------------------------------
pkgs <- c("yahoofinancer", "httr2", "dplyr", "purrr", "tidyr", "readr",
          "ggplot2", "writexl", "sandwich", "lmtest")
missing <- setdiff(pkgs, rownames(installed.packages()))
if (length(missing)) install.packages(missing, repos = "https://cloud.r-project.org")
invisible(lapply(pkgs, library, character.only = TRUE))
options(timeout = 120)

# ---- 2. Output folders ------------------------------------------------------
for (d in c("data", "results", "figures")) dir.create(d, showWarnings = FALSE)

# ---- 3. Company universe (3 peers per sector) -------------------------------
companies <- tibble(
  symbol = paste0(c(
    "SUNPHARMA", "CIPLA", "DRREDDY", "TATASTEEL", "JSWSTEEL", "SAIL",
    "BHEL", "THERMAX", "CUMMINSIND", "HINDUNILVR", "DABUR", "BRITANNIA",
    "BHARATFORG", "MOTHERSON", "SUNDRMFAST", "ARVIND", "WELSPUNLIV", "KPRMILL"
  ), ".NS"),
  Sector = rep(c("Pharma", "Steel", "Capital Goods", "FMCG",
                 "Auto Components", "Textiles"), each = 3)
)
tickers <- companies$symbol
keys <- c("symbol", "date", "period_type")

# ---- 4. Download financial statements ---------------------------------------
get_stmt <- function(type) {
  map_dfr(tickers, function(s) {
    tryCatch({
      x <- yf_get_financials(s, statement_type = type, frequency = "annual")
      Sys.sleep(0.4)
      as_tibble(x)
    }, error = function(e) {
      message(s, " ", type, ": ", conditionMessage(e))
      tibble()
    })
  }) |>
    mutate(date = as.Date(date)) |>
    filter(period_type == "12M") |>
    distinct(across(all_of(keys)), .keep_all = TRUE)
}
income   <- get_stmt("income")
balance  <- get_stmt("balance-sheet")
cashflow <- get_stmt("cash-flow")

# ---- 5. Extra fields (receivables, payables, inventory, interest, COGS) -----
fields <- paste0("annual", c("AccountsReceivable", "AccountsPayable",
                             "InterestExpense", "Inventory", "CostOfRevenue"))

get_extra <- function(s) {
  message("Additional fields: ", s)
  for (host in c("query1", "query2")) {
    ans <- tryCatch({
      url <- paste0("https://", host,
                    ".finance.yahoo.com/ws/fundamentals-timeseries/v1/finance/timeseries/", s)
      r <- request(url) |>
        req_url_query(symbol = s, type = paste(fields, collapse = ","),
                      period1 = 1672531200, period2 = as.numeric(Sys.time())) |>
        req_user_agent("Mozilla/5.0") |>
        req_timeout(30) |>
        req_retry(max_tries = 2) |>
        req_perform()
      map_dfr(resp_body_json(r)$timeseries$result, function(x) {
        f <- x$meta$type[[1]]
        map_dfr(x[[f]], function(y) {
          if (is.null(y$asOfDate)) return(tibble())
          tibble(symbol = s, date = as.Date(y$asOfDate), variable = f,
                 value = if (is.null(y$reportedValue$raw)) NA_real_
                         else as.numeric(y$reportedValue$raw))
        })
      })
    }, error = function(e) { message(conditionMessage(e)); tibble() })
    if (nrow(ans) > 0) return(ans)
  }
  tibble()
}

extra_long <- map_dfr(tickers, function(s) { x <- get_extra(s); Sys.sleep(1); x })
if (!nrow(extra_long)) stop("Additional Yahoo data unavailable; retry later.")

extra <- extra_long |>
  distinct(symbol, date, variable, .keep_all = TRUE) |>
  pivot_wider(names_from = variable, values_from = value)

# ---- 6. Combine into one raw table (explicit missing-year grid) -------------
raw <- income |>
  full_join(balance,  by = keys) |>
  full_join(cashflow, by = keys) |>
  full_join(extra,    by = c("symbol", "date")) |>
  left_join(companies, by = "symbol") |>
  filter(date %in% as.Date(paste0(2023:2026, "-03-31"))) |>
  arrange(symbol, date)

required <- c("operating_revenue", "cost_of_revenue", "annualAccountsReceivable",
              "annualAccountsPayable", "inventory", "annualInterestExpense", "ebit",
              "total_assets", "total_debt", "operating_cash_flow", "current_assets",
              "current_liabilities", "gross_profit", "working_capital", "pretax_income")
for (nm in setdiff(c(required, "annualInventory", "annualCostOfRevenue"), names(raw)))
  raw[[nm]] <- NA_real_

raw <- expand_grid(symbol = tickers, date = as.Date(paste0(2023:2026, "-03-31"))) |>
  left_join(select(raw, -Sector), by = c("symbol", "date")) |>
  left_join(companies, by = "symbol")
stopifnot(!anyDuplicated(raw[c("symbol", "date")]))

# ---- 7. Data validation (no zero imputation) --------------------------------
audit <- raw |> transmute(
  symbol, Sector, date,
  complete = if_all(all_of(required), ~ is.finite(.x)),
  gross_ok = abs(operating_revenue - cost_of_revenue - gross_profit) <= 1,
  wc_ok    = abs(current_assets - current_liabilities - working_capital) <= 1,
  ebit_ok  = abs(pretax_income + annualInterestExpense - ebit) <= 1,
  inv_ok   = abs(inventory - annualInventory) <= 1,
  cost_ok  = abs(cost_of_revenue - annualCostOfRevenue) <= 1
)
coverage <- audit |> group_by(Sector, symbol) |>
  summarise(years_complete = sum(complete), .groups = "drop")
print(coverage, n = Inf)

# One-line validation summary for the README
cat("\nFirm-years passing every check:",
    sum(with(audit, complete & gross_ok & wc_ok & ebit_ok & inv_ok & cost_ok), na.rm = TRUE),
    "of", nrow(audit), "\n")

write_csv(raw,   "data/raw_financials.csv")
write_csv(audit, "data/validation.csv")
write_csv(extra, "data/additional_financial_data.csv")

# ---- 8. Working capital metrics ---------------------------------------------
# Average balances over adjacent fiscal years; INR -> crore = / 1e7
wc <- raw |>
  arrange(symbol, date) |>
  group_by(symbol) |>
  mutate(
    adjacent = as.integer(format(date, "%Y")) - as.integer(format(lag(date), "%Y")) == 1,
    avg_recv = (annualAccountsReceivable + lag(annualAccountsReceivable)) / 2,
    avg_inv  = (inventory + lag(inventory)) / 2,
    avg_pay  = (annualAccountsPayable + lag(annualAccountsPayable)) / 2
  ) |>
  ungroup() |>
  filter(adjacent, operating_revenue > 0, cost_of_revenue > 0,
         if_all(c(avg_recv, avg_inv, avg_pay), ~ is.finite(.x) & .x >= 0)) |>
  mutate(
    FY  = as.integer(format(date, "%Y")),
    dso = 365 * avg_recv / operating_revenue,
    dio = 365 * avg_inv  / cost_of_revenue,
    dpo = 365 * avg_pay  / cost_of_revenue,
    ccc = dso + dio - dpo,
    ccc_sales = 365 * (avg_recv + avg_inv - avg_pay) / operating_revenue,  # sensitivity check
    operating_wc_cr = (avg_recv + avg_inv - avg_pay) / 1e7,
    interest_cover = if_else(annualInterestExpense > 0, ebit / annualInterestExpense, NA_real_),
    current_ratio  = if_else(current_liabilities > 0, current_assets / current_liabilities, NA_real_),
    leverage   = if_else(total_assets > 0, total_debt / total_assets, NA_real_),
    log_assets = if_else(total_assets > 0, log(total_assets / 1e7), NA_real_)
  )
if (!nrow(wc)) stop("No valid consecutive-year working capital observations.")

# ---- 9. Indicative cash release ---------------------------------------------
# Bring receivable and inventory days down to the same-year sector median
# (needs >= 3 peers). Payables are NOT assumed to be extended.
wc <- wc |>
  group_by(Sector, FY) |>
  mutate(
    peers = n_distinct(symbol),
    target_dso = if (peers[1] >= 3) median(dso) else NA_real_,
    target_dio = if (peers[1] >= 3) median(dio) else NA_real_,
    recv_release_cr = pmax(dso - target_dso, 0) * operating_revenue / 365 / 1e7,
    inv_release_cr  = pmax(dio - target_dio, 0) * cost_of_revenue  / 365 / 1e7,
    release_cr = recv_release_cr + inv_release_cr,
    release_pct_sales = 100 * release_cr / (operating_revenue / 1e7)
  ) |>
  ungroup()

# ---- 10. Sector summary -----------------------------------------------------
# NOTE: ccc_iqr is computed on company-level CCC. It must be calculated BEFORE
# ccc is overwritten by its own median, otherwise the IQR is always 0.
sector <- wc |>
  group_by(Sector, FY) |>
  summarise(
    firms     = n_distinct(symbol),
    ccc_iqr   = IQR(ccc),
    dso       = median(dso),
    dio       = median(dio),
    dpo       = median(dpo),
    ccc_sales = median(ccc_sales),
    release_cr = if (all(is.na(release_cr))) NA_real_ else sum(release_cr),
    ccc       = median(ccc),
    .groups = "drop"
  ) |>
  select(Sector, FY, firms, ccc_iqr, dso, dio, dpo, ccc, ccc_sales, release_cr)

latest <- filter(sector, FY == 2026)
print(latest, n = Inf, width = Inf)

# ---- 11. Exploratory regression (association, not causation) ----------------
regdata <- wc |>
  mutate(log_cover = log(interest_cover)) |>
  filter(if_all(c(log_cover, ccc, leverage, log_assets), is.finite))

reg <- tibble(term = character(), estimate = numeric(), std_error = numeric(),
              statistic = numeric(), p_value = numeric())
assoc <- tibble(n = nrow(regdata), spearman = NA_real_)

if (nrow(regdata) > 5 && n_distinct(regdata$symbol) > 4) {
  assoc$spearman <- cor(regdata$ccc, regdata$interest_cover, method = "spearman")
  fit <- lm(log_cover ~ ccc + leverage + log_assets, data = regdata)
  ct  <- lmtest::coeftest(fit, vcov. = sandwich::vcovCL(fit, cluster = regdata$symbol, type = "HC1"))
  reg <- as_tibble(as.data.frame(unclass(ct)), rownames = "term")
  names(reg) <- c("term", "estimate", "std_error", "statistic", "p_value")
  print(ct)
}
print(assoc)

# ---- 12. Charts -------------------------------------------------------------
theme_set(theme_minimal(base_size = 12))
plots <- list(
  sector_ccc = ggplot(latest, aes(reorder(Sector, ccc), ccc, fill = Sector)) +
    geom_col(show.legend = FALSE) + coord_flip() +
    labs(x = NULL, y = "Days", title = "FY2026 median cash conversion cycle"),
  ccc_trend = ggplot(sector, aes(FY, ccc, color = Sector)) +
    geom_line() + geom_point() + scale_x_continuous(breaks = 2024:2026) +
    labs(y = "Days", title = "Median CCC over time"),
  cash_release = ggplot(filter(latest, !is.na(release_cr)),
                        aes(reorder(Sector, release_cr), release_cr, fill = Sector)) +
    geom_col(show.legend = FALSE) + coord_flip() +
    labs(x = NULL, y = "INR crore", title = "FY2026 indicative cash release"),
  cycle_components = ggplot(pivot_longer(latest, c(dso, dio, dpo), names_to = "metric"),
                            aes(Sector, value, fill = metric)) +
    geom_col(position = "dodge") + coord_flip() +
    labs(x = NULL, y = "Days", title = "FY2026 cycle components"),
  coverage_scatter = ggplot(regdata, aes(ccc, interest_cover, color = Sector)) +
    geom_point() +
    labs(x = "CCC (days)", y = "Interest coverage (x)", title = "CCC and interest coverage"),
  sensitivity = ggplot(latest, aes(ccc, ccc_sales, label = Sector)) +
    geom_abline(slope = 1, intercept = 0, linetype = 2) +
    geom_point() + geom_text(check_overlap = TRUE, nudge_y = 3) +
    labs(x = "Cost-based CCC", y = "Revenue-based proxy", title = "Denominator sensitivity (days)")
)
for (nm in names(plots)) {
  print(plots[[nm]])
  ggsave(file.path("figures", paste0(nm, ".png")), plots[[nm]], width = 9, height = 6, dpi = 300)
}

# ---- 13. Save results -------------------------------------------------------
write_csv(wc,     "results/company_results.csv")
write_csv(sector, "results/sector_results.csv")
write_csv(reg,    "results/regression_results.csv")
write_xlsx(
  list(Raw = raw, Validation = audit, Coverage = coverage, Company = wc,
       Sector = sector, Association = assoc, Regression = reg),
  "results/Working_Capital_Results.xlsx"
)
cat("\nDone. Outputs saved in /data, /results and /figures.\n")
