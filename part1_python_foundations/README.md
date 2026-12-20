# Part 1: Python Foundations

Cleaning and scoring crypto price and social-post data using core Python.
Pandas is used only to read the CSV files.

## Install and run

1. Open `part1_python_foundations.ipynb` in Google Colab.
2. Upload the `Data/` folder (it contains the 5 CSV files) to the Colab files area.
3. Install the requirement: `pip install -r requirements.txt` (Colab already has pandas).
4. Choose **Runtime -> Restart and run all**. The notebook runs top to bottom with no external call.

The random seed is set to 42.

## Data note

The data is synthetic (made by the programme team), not real market data.
The CSV files are in `Data/`.

## Files

- `part1_python_foundations.ipynb`: the notebook (code and written explanations)
- `Data/`: `prices_daily.csv`, `posts.csv`, `sentiment_lexicon.csv`, `modifiers.csv`, `coins.csv`
- `requirements.txt`

The written interpretations are in the Markdown cells of the notebook.

## Thresholds used

| Setting | Value |
|---|---|
| Unit error | close more than 20x above or below the coin's median |
| Near-duplicate post | same text and same coins within 15 minutes |
| Bot-like account | account_age_days < 60 and followers < 150 |
| Trusted day | at least 3 human posts |
| Label | positive if total >= +1, negative if <= -1, else neutral |
| Compound | total / (abs(total) + 3) |

## Cleaning rules and counts

**Prices** (4,341 rows loaded)

| Rule | Count |
|---|---|
| Symbols stripped, upper-cased, `-USD` removed | all rows |
| Both date formats parsed (parse failures: date 0) | 0 failures |
| Blank volume kept as None | 34 |
| Duplicate (symbol, date) removed, last row kept | 30 |
| Unit errors fixed by rescaling | 7 |
| High/low swapped | 8 |
| Stale rows dropped (same close as previous day, or zero volume) | 11 |
| **Clean price rows** | **4,300** |

**Posts** (33,904 rows loaded)

| Rule | Count |
|---|---|
| Blank timestamps (kept, no near-duplicate check) | 12 |
| Blank engagement (unknown) | 1,007 |
| Exact duplicate post_id removed, first kept | 501 |
| Near-duplicate removed | 975 |
| **Clean posts** | **32,428** |

**Bot-like posts:** 3,750 of 32,428 (11.6%).

**Missing days:** 546 expected days; 480 days have a price for all 8 coins.

**Lexicon:** 16 slang/emoji words added. English posts with at least one lexicon hit went from 53.9% to 70.7%.

## Design decisions

- Blank values are kept as None so one bad value never stops the notebook.
- Unit errors are rescaled only when the fixed value is close to the coin's median; otherwise the row is dropped.
- Bot-like posts are flagged, not deleted, so Part 2 can compare them with other posts.
- The rule can flag a genuine new user with few followers (false positive) and miss an old bot account.

Author: Samuvel A
