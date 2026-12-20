DROP TABLE IF EXISTS posts_scored;
DROP TABLE IF EXISTS daily_sentiment;
DROP TABLE IF EXISTS prices_daily;
DROP TABLE IF EXISTS coins;

CREATE TABLE coins (
    symbol   VARCHAR(10)  NOT NULL PRIMARY KEY,
    name     VARCHAR(50)  NOT NULL,
    category VARCHAR(50)
);

CREATE TABLE prices_daily (
    symbol      VARCHAR(10) NOT NULL,
    trade_date  VARCHAR(10) NOT NULL,
    day_no      INTEGER     NOT NULL,
    open_price  DOUBLE,
    high_price  DOUBLE,
    low_price   DOUBLE,
    close_price DOUBLE      NOT NULL,
    volume_usd  DOUBLE,
    PRIMARY KEY (symbol, trade_date),
    FOREIGN KEY (symbol) REFERENCES coins (symbol)
);

CREATE TABLE daily_sentiment (
    symbol        VARCHAR(10) NOT NULL,
    trade_date    VARCHAR(10) NOT NULL,
    day_no        INTEGER     NOT NULL,
    n_posts       INTEGER     NOT NULL,
    avg_score     DOUBLE,
    pos_share     DOUBLE,
    neg_share     DOUBLE,
    n_posts_all   INTEGER     NOT NULL,
    avg_score_all DOUBLE,
    PRIMARY KEY (symbol, trade_date),
    FOREIGN KEY (symbol) REFERENCES coins (symbol)
);

CREATE TABLE posts_scored (
    row_id     INTEGER     NOT NULL PRIMARY KEY,
    post_id    VARCHAR(20) NOT NULL,
    symbol     VARCHAR(10) NOT NULL,
    post_date  VARCHAR(10) NOT NULL,
    post_hour  INTEGER     NOT NULL,
    source     VARCHAR(20),
    is_bot     INTEGER     NOT NULL,
    raw_score  DOUBLE,
    compound   DOUBLE,
    label      VARCHAR(10),
    FOREIGN KEY (symbol) REFERENCES coins (symbol)
);
