# Part 4: SQL, Sentiment vs Price Questions

This Part loads the four tidy tables from Part 2 into a relational database and answers questions about
mood, bots and prices in SQL. The data is synthetic (made by the programme team), not real market data.

## Tools
- Python 3 in Google Colab, `pandas` and the built-in `sqlite3` module.
- Database: **SQLite** (MySQL was not used). The SQL is plain ANSI-style: only INNER and LEFT joins, no
  RIGHT/FULL joins, no CORR(), no dialect-specific date functions.

## Files
| File | What it is |
|---|---|
| `part4_sql.ipynb` | Notebook that loads the data and runs every query |
| `schema.sql` | Drops and recreates the database from scratch |
| `data/` | The four CSV tables used here |
| `requirements.txt` | Python packages |

## How to run
1. Open `part4_sql.ipynb` in Google Colab (the first cell clones this repository and enters the folder).
2. Run Runtime > Restart and run all. The notebook runs `schema.sql` first (it recreates `cryptowatch.db`),
   then loads the four CSV files, prints the row counts and runs the queries in order.

## How the tables were prepared
The four tables come from the Part 2 export and were copied into this folder's `data/`. I prepared them in
Pandas so they match the column names this Part needs:
- `prices_daily`: `date` renamed to `trade_date`.
- `daily_sentiment`: renamed `date`, `sent_mean`, `share_pos`, `share_neg` and `sent_mean_all` to `trade_date`,
  `avg_score`, `pos_share`, `neg_share` and `avg_score_all`; added `day_no` (days since 2025-01-01) and
  `n_posts_all` (all posts that day, including bot-like ones); dropped the early/late columns.
- `posts_scored`: renamed `date` and `total` to `post_date` and `raw_score`; added `post_hour` (UTC hour from
  the original timestamp); `is_bot` stored as 0/1; dropped `language` and `hits`.
- `coins`: unchanged.

## Schema design (`schema.sql`)
- Four tables: `coins`, `prices_daily`, `daily_sentiment`, `posts_scored`.
- Primary keys: `coins(symbol)`; `prices_daily` and `daily_sentiment` use (`symbol`, `trade_date`);
  `posts_scored` has its own `row_id`, because one post can list the same coin twice.
- Foreign keys: the last three tables point to `coins(symbol)`. SQLite checks them after
  `PRAGMA foreign_keys = ON`.
- `open`, `high`, `low`, `close` are stored as `open_price` and so on, to avoid reserved words.
- Dates are ISO text (`2025-01-01`). `NOT NULL` is used where a blank makes no sense (keys, `day_no`,
  `close_price`, post counts, `is_bot`).
- `DROP TABLE IF EXISTS` comes first (child tables before `coins`), so the file can be run again.

## Loading check (Task 2)
```
coins 8
prices_daily 4300
daily_sentiment 4245
posts_scored 28083
Foreign key violations: 0
```
These row counts match the Part 2 tables.

## Queries and results

### Query 1: happiest trusted days (WHERE, ORDER BY, LIMIT, alias)
```sql
SELECT symbol, trade_date, n_posts AS human_posts, ROUND(avg_score, 3) AS mood
FROM daily_sentiment
WHERE n_posts >= 3 AND avg_score > 0.4
ORDER BY avg_score DESC
LIMIT 10
```
```
symbol trade_date  human_posts  mood
  LINK 2025-01-24            3 0.628
  DOGE 2026-06-02            4 0.609
   SOL 2025-12-29            3 0.607
  LINK 2025-11-14            3 0.589
  LINK 2025-08-22            3 0.583
   XRP 2025-11-11            3 0.557
   ETH 2025-09-15            7 0.555
   BNB 2026-06-18            3 0.550
  DOGE 2025-04-25            3 0.548
   SOL 2026-05-10            3 0.542
```
Most of the happiest days rest on only 3 posts, so a single day's mood is noisy.

### Query 2: post sources (DISTINCT)
```sql
SELECT DISTINCT source FROM posts_scored ORDER BY source
```
```
  source
    news
  reddit
telegram
 twitter
```

### Query 3: five highest BTC closing prices
```sql
SELECT trade_date, ROUND(close_price, 2) AS btc_close
FROM prices_daily
WHERE symbol = 'BTC'
ORDER BY close_price DESC
LIMIT 5
```
```
trade_date  btc_close
2025-01-17   60904.18
2025-01-15   60744.04
2025-01-01   60499.94
2025-01-18   60406.66
2025-01-19   60392.90
```
All five highest BTC prices are in January 2025, at the start of the data.

### Query 4: posts, bot share and mood by source (GROUP BY)
```sql
SELECT source, COUNT(*) AS posts, ROUND(AVG(is_bot) * 100, 1) AS bot_percent,
       ROUND(AVG(compound), 3) AS mean_mood
FROM posts_scored
GROUP BY source
ORDER BY posts DESC
```
```
  source  posts  bot_percent  mean_mood
 twitter  12917         13.7      0.064
  reddit   6156          1.2     -0.027
telegram   5328         30.6      0.177
    news   3682          1.1     -0.018
```
Telegram has the most bot-like posts (30.6%) and the most positive mood. Reddit and news are almost free of
bots and slightly negative. Rows are post-coin rows, so a post about two coins counts twice.

### Query 5: coins with at least 300 trusted days (GROUP BY, HAVING)
```sql
SELECT symbol, COUNT(*) AS trusted_days, ROUND(AVG(avg_score), 3) AS mean_mood
FROM daily_sentiment
WHERE n_posts >= 3
GROUP BY symbol
HAVING COUNT(*) >= 300
ORDER BY trusted_days DESC
```
```
symbol  trusted_days  mean_mood
   BTC           545     -0.006
   ETH           536     -0.042
   SOL           473     -0.022
  DOGE           465     -0.029
   XRP           458     -0.030
   BNB           342     -0.025
   ADA           312     -0.044
```
LINK is left out because it has only 257 trusted days. `WHERE` filters single days before grouping and
`HAVING` filters the groups after grouping.

### Query 6: INNER JOIN, days with both a price and a mood
```sql
SELECT p.symbol, COUNT(*) AS days_with_both, ROUND(AVG(d.avg_score), 3) AS mean_mood
FROM prices_daily AS p
INNER JOIN daily_sentiment AS d
        ON p.symbol = d.symbol AND p.trade_date = d.trade_date
GROUP BY p.symbol
ORDER BY days_with_both DESC
```
```
symbol  days_with_both  mean_mood
   BTC             538     -0.006
   ETH             538     -0.044
   XRP             532     -0.035
  DOGE             530     -0.026
   SOL             528     -0.021
   BNB             514     -0.021
   ADA             504     -0.044
  LINK             497     -0.012
```
**Why INNER JOIN:** only days with both a price and a mood are useful for comparing the two, so days
missing on either side should be dropped. A LEFT JOIN would keep price days with an empty mood and make the
average harder to read.

### Query 7: LEFT JOIN, price days with or without any human post
```sql
SELECT p.symbol, COUNT(*) AS price_days, COUNT(d.symbol) AS days_with_posts,
       COUNT(*) - COUNT(d.symbol) AS days_without_posts
FROM prices_daily AS p
LEFT JOIN daily_sentiment AS d
       ON p.symbol = d.symbol AND p.trade_date = d.trade_date
GROUP BY p.symbol
ORDER BY days_without_posts DESC
```
```
symbol  price_days  days_with_posts  days_without_posts
  LINK         537              497                  40
   ADA         535              504                  31
   BNB         537              514                  23
   XRP         542              532                  10
  DOGE         538              530                   8
   SOL         535              528                   7
   BTC         538              538                   0
   ETH         538              538                   0
```
**Why LEFT JOIN:** the question is about the price days that have no mood, so every price day must stay in
the result. An INNER JOIN would drop exactly those days and the answer would always be zero. The price
days add up to 4,300, the number of rows in `prices_daily`.

### Query 8: bot impact per coin (trusted days)
```sql
SELECT symbol, COUNT(*) AS trusted_days,
       ROUND(AVG(avg_score), 3) AS human_only_mood,
       ROUND(AVG(avg_score_all), 3) AS all_posts_mood,
       ROUND(AVG(avg_score_all) - AVG(avg_score), 3) AS bot_effect
FROM daily_sentiment
WHERE n_posts >= 3
GROUP BY symbol
ORDER BY bot_effect DESC
```
```
symbol  trusted_days  human_only_mood  all_posts_mood  bot_effect
  DOGE           465           -0.029           0.078       0.107
   ADA           312           -0.044          -0.005       0.039
   SOL           473           -0.022           0.015       0.036
   BNB           342           -0.025          -0.024       0.001
   BTC           545           -0.006          -0.005       0.000
  LINK           257           -0.024          -0.024      -0.000
   XRP           458           -0.030          -0.030       0.000
   ETH           536           -0.042          -0.044      -0.001
```
Bots lift the average mood of DOGE by 0.107 (from slightly negative to positive), ADA by 0.039 and SOL by
0.036. For the other five coins the effect is about zero.

### Query 9: bot-like posts per coin
```sql
SELECT symbol, COUNT(*) AS posts, SUM(is_bot) AS bot_posts,
       ROUND(SUM(is_bot) * 100.0 / COUNT(*), 1) AS bot_percent
FROM posts_scored
GROUP BY symbol
ORDER BY bot_percent DESC
```
```
symbol  posts  bot_posts  bot_percent
  DOGE   4835       1843         38.1
   ADA   2498        807         32.3
   SOL   3609        666         18.5
  LINK   1434         26          1.8
   XRP   2696         38          1.4
   ETH   4360         46          1.1
   BNB   1879         21          1.1
   BTC   6772         67          1.0
```
Bot-like posts are concentrated in DOGE, ADA and SOL, which explains Query 8.

### Query 10: mood of human posts, early vs late in the day (CASE)
```sql
SELECT CASE WHEN post_hour < 12 THEN 'early (UTC 00-11)'
            ELSE 'late (UTC 12-23)' END AS half_of_day,
       COUNT(*) AS human_posts, ROUND(AVG(compound), 3) AS mean_mood
FROM posts_scored
WHERE is_bot = 0
GROUP BY half_of_day
```
```
      half_of_day  human_posts  mean_mood
early (UTC 00-11)         9573     -0.024
 late (UTC 12-23)        14996     -0.027
```
The mean mood of human posts is almost the same in both halves of the day.

## Summary for management
**Question: does social mood lead price, or follow it?** Mood follows price. In the Part 3 analysis of the
same data, mood today is only weakly linked to tomorrow's price change (correlation 0.045, which explains
about 0.2% of tomorrow's movement). It is much more closely linked to the same day's price change (0.241)
and to yesterday's (0.277). In plain words, people post after the price has moved, not before. This
result comes from the Python analysis; the SQL queries in this Part focus on data quality and bots.

**Biggest data-quality caveat: bots.** Bot-like accounts write 38% of the DOGE posts, 32% of ADA and
19% of SOL, against about 1-2% for the other coins. On DOGE they lift the average daily mood from -0.029
to +0.078, so an unfiltered score would show a bullish coin that is not bullish.

**Limits.** The data is synthetic, not real market data. Some coins have few trusted days (LINK has 257),
and many choices (the 3-post threshold, the bot rule) affect the numbers. I did not run a formal test of
whether the small 0.045 could be chance.

**Recommendation.** Do not use daily mood as a trading signal, and always remove bot-like posts before
using any sentiment score.

Author: Samuvel A
