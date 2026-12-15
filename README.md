# Working Capital Analysis of Indian Listed Companies (FY2024–FY2026)

**How much cash is tied up in day-to-day operations, which sectors carry the most, and which transaction banking solution would address it?**

This project measures how long 18 listed Indian companies take to collect from customers, hold inventory and pay suppliers. It estimates how much cash each could release and links every finding to a trade or cash management product. It is built end to end in R, from data download and validation to analysis, charts and an Excel workbook.

| | |
|---|---|
| **Coverage** | 18 companies, 6 sectors, 3 per sector |
| **Period** | Fiscal years ending March 2024, 2025 and 2026 (54 company-year observations) |
| **Source** | Yahoo Finance (`yahoofinancer` package plus the fundamentals endpoint) |
| **Tools** | R, tidyverse, ggplot2, sandwich, lmtest, writexl |
| **Currency** | INR crore (1 crore = 10 million) |

---

## Contents

1. [Why this matters for transaction banking](#1-why-this-matters-for-transaction-banking)
2. [Method](#2-method)
3. [Data and validation](#3-data-and-validation)
4. [Sector results](#4-sector-results)
5. [Company results](#5-company-results)
6. [Charts](#6-charts)
7. [Regression analysis](#7-regression-analysis)
8. [From findings to banking products](#8-from-findings-to-banking-products)
9. [Excel workbook guide](#9-excel-workbook-guide)
10. [Repository structure](#10-repository-structure)
11. [How to reproduce](#11-how-to-reproduce)
12. [Limitations](#12-limitations)
13. [Possible next steps](#13-possible-next-steps)

---

## 1. Why this matters for transaction banking

Working capital is where many trade and cash management mandates begin. A client that collects slowly, carries heavy inventory or pays suppliers quickly has a cash need that a bank can address with a product. This project shows one way to size that need from public financials before a client meeting, pitch or RFP.

---

## 2. Method

| Metric | Formula | What it tells you |
|---|---|---|
| **DSO** (days sales outstanding) | 365 × average receivables ÷ revenue | How long customers take to pay |
| **DIO** (days inventory outstanding) | 365 × average inventory ÷ cost of revenue | How long stock sits before sale |
| **DPO** (days payables outstanding) | 365 × average payables ÷ cost of revenue | How long the company takes to pay suppliers |
| **CCC** (cash conversion cycle) | DSO + DIO − DPO | Days cash is tied up in operations |
| **Indicative cash release** | Cash freed if receivable and inventory days fell to the same-year sector median | Size of the working capital opportunity |

Key choices:

- **Average balances** use two consecutive fiscal years, so FY2024 needs FY2023 data. This is why the analysis covers FY2024–FY2026.
- **Cost of revenue** is used as a proxy for cost of goods sold.
- **Cash release** only counts receivable and inventory improvements. Payables are *not* assumed to be extended, because that depends on suppliers agreeing.
- **Peer groups** need at least 3 companies for a target to be set.
- **Sensitivity check:** a revenue-based CCC is also calculated to show how much the result depends on the denominator.

---

## 3. Data and validation

Three data files are saved in `data/`:

| File | Rows × columns | Contents |
|---|---|---|
| `raw_financials.csv` | 72 × 59 | Income statement, balance sheet and cash flow items for 18 companies × 4 fiscal years (FY2023–FY2026) |
| `additional_financial_data.csv` | 72 × 7 | Receivables, payables, inventory, interest expense and cost of revenue pulled from Yahoo's fundamentals endpoint |
| `validation.csv` | 72 × 9 | Pass/fail results for each consistency check below |

**Validation result: all 72 company-years passed all six checks.**

| Check | Test |
|---|---|
| `complete` | All 15 required fields are present (no zero-filling of gaps) |
| `gross_ok` | Revenue − cost of revenue = gross profit |
| `wc_ok` | Current assets − current liabilities = working capital |
| `ebit_ok` | Pre-tax income + interest expense = EBIT |
| `inv_ok` | Inventory matches across the two Yahoo sources |
| `cost_ok` | Cost of revenue matches across the two Yahoo sources |

These checks confirm the data is complete and internally consistent. They do **not** prove it matches audited filings (see [Limitations](#12-limitations)).

---

## 4. Sector results

Sector medians, with the FY2024 → FY2026 change in CCC. Full table in `results/sector_results.csv`.

### FY2026

| Sector | DSO | DIO | DPO | CCC (days) | CCC spread (IQR) | Indicative cash release (₹ cr) |
|---|---:|---:|---:|---:|---:|---:|
| Pharma | 89.5 | 213.7 | 105.9 | **203.4** | 22.0 | 4,499 |
| Textiles | 53.4 | 154.5 | 81.8 | 124.7 | 47.5 | 272 |
| Auto Components | 76.6 | 131.5 | 112.0 | 124.7 | 85.5 | 898 |
| Steel | 19.7 | 136.2 | 56.8 | 84.1 | 28.7 | 1,810 |
| Capital Goods | 72.2 | 51.0 | 117.7 | 52.6 | 45.6 | 8,543 |
| FMCG | 20.6 | 51.2 | 136.9 | **−8.5** | 28.5 | 1,412 |

### Median CCC over time (days)

| Sector | FY2024 | FY2025 | FY2026 | Change |
|---|---:|---:|---:|---:|
| Pharma | 214.9 | 209.0 | 203.4 | −11.5 |
| Auto Components | 117.3 | 128.3 | 124.7 | +7.4 |
| Textiles | 119.9 | 120.9 | 124.7 | +4.8 |
| Steel | 84.5 | 92.6 | 84.1 | −0.4 |
| Capital Goods | 26.0 | 50.2 | 52.6 | **+26.6** |
| FMCG | −5.4 | −7.7 | −8.5 | −3.1 |

### What stands out

- **Pharma** has the longest cycle, driven by inventory of about 214 days. It improved gradually over three years.
- **FMCG** runs a negative cycle. Companies are paid by customers in about 21 days but pay suppliers in about 137 days, so suppliers effectively fund their operations.
- **Capital Goods** shows the biggest deterioration (CCC roughly doubled) and the largest cash release, but this is driven by BHEL (see below).
- **Steel** is stable on CCC but has low payable days, about 57 in FY2026.
- **Textiles and Auto Components** end FY2026 at the same median CCC (about 125 days) for different reasons: textiles hold inventory, auto components collect slowly.

---

## 5. Company results

FY2026, from `results/company_results.csv`.

| Company | Sector | DSO | DIO | DPO | CCC | Interest cover (x) | Cash release (₹ cr) |
|---|---|---:|---:|---:|---:|---:|---:|
| Dr. Reddy's | Pharma | 104.1 | 169.8 | 48.8 | 225.1 | 15.7 | 1,344 |
| Sun Pharma | Pharma | 89.5 | 301.1 | 187.3 | 203.4 | 45.6 | 3,156 |
| Cipla | Pharma | 73.3 | 213.7 | 105.9 | 181.0 | 109.3 | 0 |
| KPR Mill | Textiles | 35.1 | 156.9 | 19.0 | 172.9 | 27.7 | 27 |
| Sundram Fasteners | Auto Components | 89.6 | 131.5 | 70.6 | 150.5 | 21.7 | 218 |
| Bharat Forge | Auto Components | 76.6 | 160.0 | 112.0 | 124.7 | 6.4 | 680 |
| Welspun Living | Textiles | 64.0 | 142.6 | 81.8 | 124.7 | 3.2 | 245 |
| SAIL | Steel | 23.4 | 139.9 | 56.8 | 106.5 | 3.1 | 1,810 |
| BHEL | Capital Goods | 71.5 | 184.3 | 159.1 | 96.7 | 3.8 | **8,389** |
| JSW Steel | Steel | 19.7 | 109.5 | 45.1 | 84.1 | 4.5 | 0 |
| Arvind | Textiles | 53.4 | 154.5 | 130.1 | 77.9 | 4.6 | 0 |
| Cummins India | Capital Goods | 76.9 | 50.3 | 74.6 | 52.6 | 249.7 | 154 |
| Tata Steel | Steel | 8.1 | 136.2 | 95.1 | 49.2 | 3.2 | 0 |
| Thermax | Capital Goods | 72.2 | 51.0 | 117.7 | 5.5 | 8.5 | 0 |
| Dabur | FMCG | 22.4 | 122.6 | 153.3 | −8.3 | 20.3 | 1,412 |
| Britannia | FMCG | 8.9 | 42.1 | 59.5 | −8.5 | 31.0 | 0 |
| Motherson | Auto Components | 54.5 | 61.8 | 136.8 | −20.5 | 5.0 | 0 |
| Hindustan Unilever | FMCG | 20.6 | 51.2 | 136.9 | −65.2 | 34.7 | 0 |

**Reading the cash release column**

- A figure of **0** means the company is already at or better than its sector median, not that it has no working capital.
- **BHEL alone is about ₹8,389 cr** of Capital Goods' ₹8,543 cr. Its CCC rose from about 15 days in FY2024 to about 97 in FY2026.
- **Sun Pharma (₹3,156 cr)** and **SAIL (₹1,810 cr)** each account for most of their sector's total.
- Because releases are measured against a three-company median, one large company can dominate a sector total.

---

## 6. Charts

All charts are saved in `figures/`.

### FY2026 median cash conversion cycle
![FY2026 median cash conversion cycle by sector](figures/sector_ccc.png)

### Median CCC over time
![Median CCC over time by sector](figures/ccc_trend.png)

### FY2026 cycle components (DSO, DIO, DPO)
![FY2026 cycle components by sector](figures/cycle_components.png)

### FY2026 indicative cash release
![FY2026 indicative cash release by sector](figures/cash_release.png)

### CCC and interest coverage
![CCC versus interest coverage](figures/coverage_scatter.png)

### Denominator sensitivity (cost-based vs revenue-based CCC)
![Cost-based versus revenue-based CCC](figures/sensitivity.png)

On the sensitivity chart, points below the dashed line have a lower revenue-based CCC than cost-based CCC. Pharma is the clearest case: about 203 days on a cost basis but about 115 on a revenue basis. **The sector ranking is the same either way, but the size of the numbers depends on the method.**

---

## 7. Regression analysis

**Question:** is a longer cash conversion cycle associated with weaker ability to cover interest payments?

**Model:** `log(interest coverage) ~ CCC + leverage + log(total assets)`, using 54 company-year observations with standard errors clustered by company. Output in `results/regression_results.csv`.

| Variable | Coefficient | Std. error | t-stat | p-value |
|---|---:|---:|---:|---:|
| Intercept | 5.008 | 1.410 | 3.55 | 0.0008 |
| CCC (days) | 0.0026 | 0.0015 | 1.74 | 0.087 |
| Leverage (debt ÷ assets) | −8.005 | 1.645 | −4.87 | <0.001 |
| Log total assets | −0.137 | 0.134 | −1.02 | 0.313 |

The Spearman rank correlation between CCC and interest coverage is **0.186** (n = 54).

**How to read it**

- **Leverage** is the clear result. Higher debt relative to assets is strongly associated with lower coverage, which is what you would expect.
- **CCC** has a small *positive* coefficient with weak significance (p ≈ 0.09). That is counterintuitive, since longer cycles should not improve coverage. The likely explanation is pharma, which combines long cycles with high margins and little debt (see the scatter chart). It is not evidence that a longer cycle helps.
- **Company size** is not significant.

**Caveats:** this is an association, not a causal estimate. With 18 companies, clustered standard errors tend to be too optimistic, and the 54 observations are repeat years for the same firms, not independent data points. Adding sector controls would be a sensible next step.

---

## 8. From findings to banking products

| Pattern in the data | Example companies | Product angle |
|---|---|---|
| High receivable days | Dr. Reddy's (104), Sundram Fasteners (90), Sun Pharma (90) | Receivables finance, factoring, collections solutions |
| High inventory days | Sun Pharma (301), Cipla (214), BHEL (184) | Inventory-linked financing |
| Low payable days relative to peers | Dr. Reddy's (49), JSW Steel (45), KPR Mill (19) | Supplier finance / payables programmes |
| Large and growing cash release | BHEL, Sun Pharma, SAIL | Priority for a working capital review and cash management mandate |
| Already negative CCC | HUL, Motherson, Britannia | Likely strong supplier terms; focus on liquidity and payments efficiency rather than financing |

These are screening signals for starting a client conversation, not recommendations. Any real mandate would need the client's actual terms, contracts and balance sheet.

---

## 9. Excel workbook guide

`results/Working_Capital_Results.xlsx` holds everything in one file, so it can be reviewed without running any code.

| Sheet | Size | What it contains |
|---|---|---|
| **Raw** | 72 × 59 | Source financials for every company and year (FY2023–FY2026) |
| **Validation** | 72 × 9 | Pass/fail on each data check |
| **Coverage** | 18 × 3 | Number of complete years per company (all have 4) |
| **Company** | 54 × 81 | All company-level metrics: DSO, DIO, DPO, CCC, interest cover, current ratio, leverage, target days and cash release |
| **Sector** | 18 × 10 | Sector medians by year, including CCC spread and cash release |
| **Association** | 1 × 2 | Observation count and Spearman correlation |
| **Regression** | 4 × 5 | Regression coefficients, standard errors, t-stats and p-values |

**Key columns in the Company sheet**

| Column | Meaning |
|---|---|
| `dso`, `dio`, `dpo`, `ccc` | Days metrics (cost-based) |
| `ccc_sales` | Revenue-based CCC, used for the sensitivity check |
| `operating_wc_cr` | Average receivables + inventory − payables, in ₹ crore |
| `interest_cover` | EBIT ÷ interest expense |
| `current_ratio` | Current assets ÷ current liabilities |
| `leverage` | Total debt ÷ total assets |
| `target_dso`, `target_dio` | Same-year sector median used as the benchmark |
| `recv_release_cr`, `inv_release_cr`, `release_cr` | Cash release from receivables, from inventory, and in total (₹ crore) |
| `release_pct_sales` | Cash release as a percentage of revenue |

---

## 10. Repository structure

```
India-Working-Capital-Analysis/
├── README.md
├── working_capital_analysis.R          # full pipeline: download > validate > analyse > charts > export
├── data/
│   ├── raw_financials.csv
│   ├── additional_financial_data.csv
│   └── validation.csv
├── results/
│   ├── Working_Capital_Results.xlsx    # all tables in one workbook
│   ├── company_results.csv
│   ├── sector_results.csv
│   └── regression_results.csv
└── figures/
    ├── sector_ccc.png
    ├── ccc_trend.png
    ├── cycle_components.png
    ├── cash_release.png
    ├── coverage_scatter.png
    └── sensitivity.png
```

---

## 11. How to reproduce

1. Install [R](https://cran.r-project.org/) and [RStudio](https://posit.co/download/rstudio-desktop/).
2. Download this repository and open `working_capital_analysis.R` in RStudio.
3. Set the working directory to the repository folder (*Session > Set Working Directory > To Source File Location*).
4. Click **Source**. Missing packages install automatically, and results are written to `data/`, `results/` and `figures/`.

The script prints how many firm-years passed all validation checks. Yahoo Finance data can change or become unavailable, so re-running later may give slightly different numbers.

---

## 12. Limitations

- **Small, selected sample.** Three companies per sector is not representative of a whole sector. Treat the sector medians as case studies.
- **Concentration.** Sector cash release totals can be dominated by one company, such as BHEL in Capital Goods.
- **Unofficial data.** Yahoo Finance is not an audited source. The validation checks confirm internal consistency, not accuracy against annual reports. Key figures should be checked against audited consolidated filings before any real client use.
- **Proxies.** Cost of revenue stands in for COGS, and the cash release is an indicative estimate that assumes moving to the peer median is achievable.
- **Short window.** Three years of observations cannot separate trend from one-off movements.
- **Exploratory regression.** It shows association only, with few clusters and no sector controls.

---

## 13. Possible next steps

- Check key figures for BHEL, Sun Pharma and SAIL against annual reports.
- Widen each sector to 8–10 companies and weight by size.
- Add sector fixed effects to the regression.
- Add a payables-extension scenario and a cost-of-funds estimate to turn cash release into an interest saving.
- Add a column mapping each company to a suggested product.

---

## About

Built by **[Your Name]** as a project exploring working capital and transaction banking.
[LinkedIn](https://www.linkedin.com/in/your-profile) · [Email](mailto:your@email.com)
