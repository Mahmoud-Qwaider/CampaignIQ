# CampaignIQ | Analytics & ML

A retrospective analytics and machine learning study on bank telemarketing data. It asks one question: **with limited outreach capacity, can a model rank prospects by their likelihood of subscribing to a term deposit better than random selection?**

This is an educational portfolio project. It is **not production-ready** and does not demonstrate real-world business impact (see [Limitations](#fairness-findings-and-limitations)).

**Author:** Mahmoud Quweider

**[View Interactive Executive Report](https://mahmoud-qwaider.github.io/CampaignIQ/)**

## Key Result

On a chronological test set of 6,179 historical records, selecting the top 1,235 records (about 20%) by model score gave a **47.29%** response rate, compared with **38.45%** expected from random selection of the same size. That is approximately **109 additional historical positive outcomes** within the same selection budget.

This is a retrospective comparison against a mathematical expectation. It is not a demonstrated improvement in a real campaign.

![CampaignIQ Power BI dashboard](dashboard/CampaignIQ_Dashboard.png)

## Business problem

A bank marketing team can only contact a fraction of its prospects. Historically, 11.27% of the records in this dataset ended in a subscription. The project explores the data, builds a model that uses only information assumed to be available before a call, and measures how it ranks records when only the top 20% can be selected.

## Dataset

- **Source:** Moro, S., Rita, P., & Cortez, P. (2014). *Bank Marketing* [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C5K306 ([dataset page](https://archive.ics.uci.edu/dataset/222/bank+marketing))
- **File used:** `bank-additional-full.csv`, 41,188 records and 21 columns, May 2008 to November 2010.
- **License:** [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The licence applies to the dataset, not to the code in this repository.
- **Modifications made in this project** (`notebooks/01_analysis.ipynb`):
  - Added one derived column, `pdays_elapsed`, which is `pdays` with the sentinel value 999 ("not previously contacted") replaced by a missing value. The cleaned file therefore has 22 columns.
  - Saved the result as a comma-separated file, `data/bank_marketing_cleaned.csv`. The original is semicolon-separated.
  - No rows were removed. The 12 exact duplicate rows found in the data were kept, and `unknown` category values were kept as-is.
- Records are historical contacts, not verified unique customers or individual calls.

## Technologies

Python 3.12, pandas, scikit-learn, matplotlib, Jupyter, PostgreSQL (Supabase), Power BI. Pinned versions are in [requirements.txt](requirements.txt).

## Methodology

**Exploratory analysis** (`notebooks/01_analysis.ipynb`): data-quality checks (unknown values, missing values, duplicates, invalid ranges), then subscription rates by contact channel, previous campaign outcome, job and month.

**SQL** (`sql/campaign_analysis.sql`): PostgreSQL queries on the cleaned data, covering a KPI summary, a CTE for contact channels, a window function for job ranking, previous-campaign and monthly performance. It was written for Supabase and does not include credentials or import the CSV.

**Modeling** (`notebooks/02_modeling.ipynb`):
- Target: `y` (subscribed or not). Binary classification, predicting before the call.
- Chronological 70/15/15 split in original row order (no shuffling): 28,831 training, 6,178 validation, 6,179 test records.
- Final feature set (A): `age`, `job`, `marital`, `education`, `default`, `housing`, `loan`, `pdays`, `previous`, `poutcome`. Call duration and current-campaign contact fields were excluded as post-call or unverified. Economic indicators were also excluded because their pre-call availability is unverified.
- Preprocessing (one-hot encoding, scaling, `pdays` handling) was fitted on training data only.
- Compared a majority-class baseline, Logistic Regression and Random Forest on validation data, using Average Precision as the selection metric.
- Selected model: Random Forest, 100 trees, minimum 20 records per leaf, random state 42. The classification threshold was chosen on validation data (maximum F1). Neither was changed after the final test evaluation.
- Business evaluation: select the top 20% of test records by model score (1,235 of 6,179) and compare with the expected result of random selection of the same size.

## Results

All results are based on **historical** records. The descriptive statistics below use the full dataset; the model results further down use only the chronological test set.

**Descriptive analysis (full dataset, 41,188 records):**

| Finding | Value |
|---|---|
| Subscriptions | 4,640 (11.27%) |
| Cellular vs. telephone conversion | 14.74% vs. 5.23% |
| Previous campaign: success / failure / none | 65.11% / 14.23% / 8.83% |

These are historical associations, not causal effects.

**Model evaluation (test set only: 6,179 historical records, 2,376 positive outcomes, a 38.45% positive rate).** Fixed budget: top 20% of records (1,235 selected):

| Metric | Random selection (expected) | Model ranking (observed) |
|---|---:|---:|
| Positive outcomes | 474.89 | 584 |
| Response rate | 38.45% | 47.29% |
| Capture rate | 19.99% | 24.58% |

The model-selected records contain about 109 more historical positive outcomes than the random expectation. The random figure is a mathematical expectation, not a run experiment.

**Classification at the validation-selected threshold:** accuracy 61.73%, precision 50.21%, recall 55.64%, F1 52.78%. Average Precision is 46.54% (random-ranking reference: 38.45%). Accuracy is only slightly above an always-"no" rule on this test set (61.55%), so it should not be read as the headline metric.

## Fairness findings and limitations

Selection and capture rates differ sharply by age group in the top-20% selection:

| Age group | Selection rate | Capture rate |
|---|---:|---:|
| Under 30 | 27.78% | 32.66% |
| 30–44 | 2.75% | 4.39% |
| 45–59 | 1.35% | 1.38% |
| 60+ | 89.23% | 92.01% |

These disparities raise a fairness concern that needs investigation. Age alone does not prove or rule out unjustified discrimination. Fairness was not assessed for other groups.

Other limitations:
- Retrospective analysis. No campaign was run, and there is no causal uplift, ROI or savings estimate.
- Data covers 2008–2010 contacted records, which may not represent all customers or current conditions. There are no unique customer IDs.
- The positive rate differs between periods (full dataset 11.27%, test set 38.45%). This is a change in the observed outcome distribution; it does not by itself establish concept drift.
- Exploratory analysis of the full dataset happened before the chronological split.
- Real-world pre-call availability of the features is unverified, and model scores are not verified calibrated probabilities.

**Recommendation from the decision brief:** validate on recent independent data, review fairness with risk and compliance stakeholders, and only then consider a controlled pilot.

## Reports

- [Interactive HTML brief](https://mahmoud-qwaider.github.io/CampaignIQ/) (live on GitHub Pages; source: [docs/index.html](docs/index.html))
- [Executive Brief (PDF)](reports/CampaignIQ%20Executive%20Brief.pdf)
- [CampaignIQ (PDF)](reports/CampaignIQ.pdf)
- [Decision Brief (Markdown)](reports/M7.4%20-%20Decision%20Brief.md)
- [Dashboard Insights (Markdown)](reports/M4.4%20-%20Dashboard%20Insights.md)

## Repository structure

```
.
├── dashboard/
│   ├── CampaignIQ.pbix              # Power BI report
│   └── CampaignIQ_Dashboard.png     # Dashboard screenshot
├── data/
│   ├── bank-additional-full.csv     # Original UCI file (semicolon-separated)
│   └── bank_marketing_cleaned.csv   # Cleaned file (+ pdays_elapsed)
├── docs/
│   └── index.html                   # Interactive executive brief
├── notebooks/
│   ├── 01_analysis.ipynb            # Data checks, EDA, cleaning
│   └── 02_modeling.ipynb            # Modeling, ranking, fairness
├── reports/                         # PDF and Markdown reports
├── sql/
│   └── campaign_analysis.sql        # PostgreSQL analysis queries
└── requirements.txt
```

## Reproduction

The notebooks were developed with Python 3.12 on Windows. `requirements.txt` includes some Windows-only packages (for example `pywinpty`), so installing it on another OS may need adjustment.

```bash
python -m venv .venv
# Windows:  .venv\Scripts\activate      macOS/Linux:  source .venv/bin/activate
pip install -r requirements.txt
jupyter lab
```

Run the notebooks from the `notebooks/` folder, because they read `../data/...` by relative path:

1. `01_analysis.ipynb` reads the raw file and regenerates `data/bank_marketing_cleaned.csv`.
2. `02_modeling.ipynb` reads `data/bank-additional-full.csv`.

## Power BI

The dashboard (`dashboard/CampaignIQ.pbix`) reads the cleaned CSV through a `DataFilePath` parameter so that no personal path is stored in the file.

1. Open `dashboard/CampaignIQ.pbix` in Power BI Desktop.
2. Go to **Home > Transform data > Edit parameters**.
3. Set `DataFilePath` to the full path of `bank_marketing_cleaned.csv` on your machine, for example `C:\CampaignIQ\data\bank_marketing_cleaned.csv`.
4. Click **OK**, then **Refresh**.

## Author

Mahmoud Quweider

## License

- **Project code:** no software license has been assigned yet.
- **Dataset:** licensed separately under CC BY 4.0 (see [Dataset](#dataset)).
- **Embedded font ("CampaignIQ Serif"):** the interactive HTML brief (`docs/index.html`) embeds a modified, renamed subset of the Lora typeface, © 2011 The Lora Project Authors. The subset has a reduced character set and was renamed because "Lora" is a Reserved Font Name; glyph outlines and metrics are unchanged. It is licensed under the SIL Open Font License 1.1, which applies to the font only. The full license text is in [docs/Lora-OFL.txt](docs/Lora-OFL.txt) and in a comment at the top of the HTML file. This project is not affiliated with or endorsed by the Lora authors.
