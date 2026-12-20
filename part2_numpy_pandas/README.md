# Part 2: NumPy & Pandas

Vectorised cleaning of prices and posts, daily sentiment per coin, a coin x day panel with
return, volatility and lag features, and four tidy tables for the SQL part.

## Install and run

1. Open `part2_numpy_pandas.ipynb` in Google Colab.
2. Make sure the `data/` folder (5 CSV files) is next to the notebook.
3. Install the requirements: `pip install -r requirements.txt` (Colab already has both).
4. Choose **Runtime -> Restart and run all**. The notebook runs offline from `data/`.

The random seed is 42. The written interpretations are in the Markdown cells of the notebook.

## Data note

The data is synthetic (made by the programme team), not real market data.

## Files

- `part2_numpy_pandas.ipynb`: the notebook
- `data/`: the five input CSV files
- `tables/`: the four exported tables (`coins.csv`, `prices_daily.csv`, `daily_sentiment.csv`, `posts_scored.csv`)
- `requirements.txt`

## Cleaning rules (prices)

| Rule | Count |
|---|---|
| Symbols stripped and upper-cased, `-USD` removed, dates parsed | all rows |
| Duplicate (symbol, date), last row kept | 30 |
| Unit error: close more than 20x above or below the coin's median, rescaled by 100, 1000, 0.01 or 0.001 | 7 |
| High below low, swapped | 8 |
| Stale rows: same close as the previous row, or zero volume | 11 |
| **Clean price rows** | **4,300** |

These counts are asserted to be equal to the Part 1 counts.

## Cleaning rules (posts)

| Rule | Count |
|---|---|
| Exact duplicate post_id, first kept | 501 |
| Near duplicate: same text and same coins within 15 minutes of the last kept copy | 975 |
| **Clean posts** | **32,428** |
| Bot-like (account age under 60 days and followers under 150) | 3,750 |
| English posts | 27,570 |

Blank timestamps (12) are kept in the clean posts but have no date, so they are left out of the
daily tables. Blank engagement (1,007) is treated as unknown. All counts are asserted to match Part 1.

## Calendar and returns

- The panel has exactly 8 coins x 546 days = 4,368 rows. Missing days stay as NaN rows
  (4,300 rows have a price, 68 do not).
- Log returns are computed only between consecutive days, so a gap gives NaN and never a fake
  multi-day return.
- Rolling volatility uses 7 days (min_periods 5) and 30 days (min_periods 20).
- Missing prices are forward-filled only for the drawdown and rebased-index arrays.

## Sentiment

- Posts are scored with the Part 1 scorer and the extended lexicon (16 added slang/emoji words).
- Daily sentiment per coin uses human (not bot-like) English posts only. Bot-inclusive and
  early/late (UTC 00-11, 12-23) versions are also computed.
- Bot-like posts are far more bullish (mean +0.59) than other posts (mean -0.03).

## Sentiment threshold decision

A day counts as trusted when it has at least 3 human posts. Coverage by coin:

| Coin | Trusted days |
|---|---|
| BTC | 99.8% |
| ETH | 98.2% |
| SOL | 86.6% |
| DOGE | 85.2% |
| XRP | 83.9% |
| BNB | 62.6% |
| ADA | 57.1% |
| LINK | 47.1% |

A higher threshold gives more reliable scores but removes more days, especially for LINK, ADA and
BNB. A lower threshold keeps more days but makes the score noisier, so 3 is a middle choice.

## Merge design

- Prices are the left side: the daily sentiment is left-merged onto the 4,368-row panel with
  `validate="one_to_one"`, and the row count is asserted to stay at 4,368.
- The market-wide index is merged by date with `validate="many_to_one"`.
- MARKET rows (posts without a coin) do not match any coin and are dropped by the merge.

## Lag features and checks

Lag columns are created with `groupby("symbol").shift()`. Checks that passed:

1. Every date step inside a coin is exactly one calendar day.
2. `sent_lag1` and `ret_lag1` equal the previous day's own value.
3. The first day of every coin has no lag.

## Exported tables (`tables/`)

| Table | Rows |
|---|---|
| coins.csv | 8 |
| prices_daily.csv (valid price rows, ISO text dates, day_no) | 4,300 |
| daily_sentiment.csv (every coin-day with at least one human English post; the 3-post rule is applied later) | 4,245 |
| posts_scored.csv (one row per English post and mentioned coin, no MARKET rows) | 28,083 |

Author: Samuvel A
