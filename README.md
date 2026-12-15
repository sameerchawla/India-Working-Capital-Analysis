# Working Capital Analysis of Indian Listed Companies (FY2024–FY2026)

**How much cash is tied up in day-to-day operations, which sectors carry the most, and which transaction banking solution would address it?**

I built this project in R to answer that question for 18 listed Indian companies across six sectors. It measures how long each company takes to collect from customers, hold inventory and pay suppliers, estimates how much cash could be released, and links each finding to a trade or cash management product.

**Tools:** R (tidyverse, ggplot2, sandwich, lmtest) · **Data:** Yahoo Finance · **Period:** fiscal years ending March 2024, 2025 and 2026

---

## Why this matters for transaction banking

Working capital is where trade and cash management mandates begin. A client with slow collections, heavy inventory or short supplier terms has a cash need that a bank can solve with a product.

| What the data shows | What a bank could offer |
|---|---|
| High receivable days (DSO) | Receivables finance, factoring, collections solutions |
| High inventory days (DIO) | Inventory-linked and pre-shipment financing |
| Low payable days (DPO) | Supplier finance / payables programmes |

---

## Method in brief

- **DSO** = 365 × average receivables ÷ revenue
- **DIO** = 365 × average inventory ÷ cost of revenue
- **DPO** = 365 × average payables ÷ cost of revenue
- **Cash conversion cycle (CCC)** = DSO + DIO − DPO
- **Indicative cash release** = the cash freed if a company's receivable and inventory days fell to its sector median in the same year. Payables are *not* assumed to be extended.
- Balances are averaged over two consecutive fiscal years. Figures are in INR crore.
- Cost of revenue is used as a proxy for cost of goods sold. A revenue-based CCC is also calculated as a sensitivity check.
- Data checks (gross profit, working capital, EBIT, inventory and cost reconciliations) are saved in `data/validation.csv`. No missing values were filled with zeros.

---

## Key results (FY2026, sector medians)

| Sector | DSO | DIO | DPO | CCC (days) | Indicative cash release (₹ cr) |
|---|---:|---:|---:|---:|---:|
| Pharma | 89.5 | 214 | 106 | **203** | 4,499 |
| Textiles | 53.4 | 155 | 81.8 | 125 | 272 |
| Auto Components | 76.6 | 132 | 112 | 125 | 898 |
| Steel | 19.7 | 136 | 56.8 | 84 | 1,810 |
| Capital Goods | 72.2 | 51.0 | 118 | 53 | 8,543 |
| FMCG | 20.6 | 51.2 | 137 | **−8** | 1,412 |

**Takeaways**

- **Pharma has the longest cycle**, driven mainly by inventory (about 214 days).
- **FMCG runs a negative cycle.** Suppliers are paid in roughly 137 days, against about 21 days to collect from customers.
- **Capital Goods shows the largest cash release**, but most of it comes from one company (BHEL), whose CCC rose from about 15 days in FY2024 to about 97 in FY2026.
- **Sector rankings hold under both CCC definitions**, but the size of the numbers depends on the denominator used (see the sensitivity chart).

---

## Charts

### FY2026 median cash conversion cycle
![Sector CCC](figures/sector_ccc.png)

### Median CCC over time
![CCC trend](figures/ccc_trend.png)

### FY2026 cycle components (DSO, DIO, DPO)
![Cycle components](figures/cycle_components.png)

### FY2026 indicative cash release
![Cash release](figures/cash_release.png)

### CCC and interest coverage
![Coverage scatter](figures/coverage_scatter.png)

### Denominator sensitivity (cost-based vs revenue-based CCC)
![Sensitivity](figures/sensitivity.png)

---

## Exploratory regression

I tested whether CCC is associated with interest coverage (log-transformed), controlling for leverage and company size, with standard errors clustered by company.

- Leverage is strongly negatively associated with coverage (as expected).
- CCC has a small positive coefficient that is only weakly significant (p ≈ 0.09). This is likely driven by pharma, which has long cycles but high margins and low debt.
- This is an **association, not a causal finding**. With 18 companies the clustered standard errors are likely too optimistic.

Full output: `results/regression_results.csv`.

---

## Repository structure

```
├── README.md
├── working_capital_analysis.R      # full pipeline: download → clean → analyse → charts
├── data/
│   ├── raw_financials.csv
│   ├── additional_financial_data.csv
│   └── validation.csv
├── results/
│   ├── company_results.csv
│   ├── sector_results.csv
│   ├── regression_results.csv
│   └── Working_Capital_Results.xlsx   # all tables in one workbook
└── figures/
    └── (6 PNG charts shown above)
```

## How to reproduce

1. Install R and RStudio.
2. Download this repository and open `working_capital_analysis.R` in RStudio.
3. Set the working directory to the repository folder (*Session → Set Working Directory → To Source File Location*).
4. Click **Source**. Missing packages install automatically. Outputs are written to `data/`, `results/` and `figures/`.

Yahoo Finance data can change or become unavailable, so re-running later may give slightly different numbers.

---

## Limitations

- **Small sample.** Three companies per sector is a selected group, not a representative sample. Treat the sector medians as case studies, not sector-wide conclusions.
- **Concentration.** Cash release totals can be dominated by a single company (e.g. BHEL in Capital Goods).
- **Data source.** Yahoo Finance is an unofficial source. Key figures should be checked against audited annual reports before any real client use.
- **Proxies.** Cost of revenue stands in for COGS, and the cash-release estimate is indicative, not a financing recommendation.

---

## About

Built by **Sameer Chawla** as a project exploring working capital and transaction banking.
[LinkedIn](https://www.linkedin.com/in/your-profile) · [Email](mailto:your@email.com)
