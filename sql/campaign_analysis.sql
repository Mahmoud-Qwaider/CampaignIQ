-- CampaignIQ | Analytics & ML
-- M3: SQL for Business Questions | PostgreSQL / Supabase
-- Source: UCI Bank Marketing, bank-additional-full.csv (CC BY 4.0)
-- https://archive.ics.uci.edu/dataset/222/bank+marketing
-- Analysis input: data/bank_marketing_cleaned.csv (41,188 records, 22 columns).
-- Historical records, not verified unique customers or individual calls.
-- All executable statements below are read-only. Run individually to inspect results.
-- Setup is retained in a comment to prevent accidental table recreation.
-- For a fresh database only, execute the setup separately, then import the cleaned
-- CSV into public.bank_marketing through Supabase Table Editor (once, into an empty table).
-- The script does not import the local CSV or require credentials.
-- PostgreSQL row order is not guaranteed; use the original ordered CSV for temporal ML splits.
-- Descriptive group differences are associations, not causal effects.

-- ============================================================
-- M3.1 - Create Bank Marketing Table | DDL (setup, not a test)
-- ============================================================
/*
CREATE TABLE public.bank_marketing (
    age INTEGER,
    job TEXT,
    marital TEXT,
    education TEXT,
    "default" TEXT,
    housing TEXT,
    loan TEXT,
    contact TEXT,
    month TEXT,
    day_of_week TEXT,
    duration INTEGER,
    campaign INTEGER,
    pdays INTEGER,
    previous INTEGER,
    poutcome TEXT,
    "emp.var.rate" DOUBLE PRECISION,
    "cons.price.idx" DOUBLE PRECISION,
    "cons.conf.idx" DOUBLE PRECISION,
    euribor3m DOUBLE PRECISION,
    "nr.employed" DOUBLE PRECISION,
    y TEXT,
    pdays_elapsed DOUBLE PRECISION
);

ALTER TABLE public.bank_marketing
ENABLE ROW LEVEL SECURITY;
*/

-- M3.1 - Verify Table Schema | Validation
-- Expected: 22 columns (5 integer, 11 text, 6 double precision).
SELECT
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
    AND table_name = 'bank_marketing'
ORDER BY ordinal_position;

-- M3.1 - Verify Row Count | Validation
-- Observed: 41188. Matching counts alone do not prove full data equality.
SELECT COUNT(*) AS total_records
FROM public.bank_marketing;

-- M3.1 - Verify Subscription Counts | Validation
-- Observed: no=36548, yes=4640.
SELECT
    y,
    COUNT(*) AS total_records
FROM public.bank_marketing
GROUP BY y;

-- ============================================================
-- M3.2 - SQL Queries & Business Analysis
-- ============================================================
-- M3.2 - SELECT Basic Columns | Learning
-- LIMIT without ORDER BY does not guarantee original CSV row order.
SELECT age, job, y
FROM public.bank_marketing
LIMIT 10;

-- M3.2 - WHERE Filter Subscriptions | Learning
SELECT age, job, y
FROM public.bank_marketing
WHERE y = 'yes'
LIMIT 10;

-- M3.2 - Job Distribution | Analysis
-- Observed: 12 groups, including unknown. Counts are records, not unique people.
SELECT
    job,
    COUNT(*) AS total_records
FROM public.bank_marketing
GROUP BY job
ORDER BY total_records DESC;

-- M3.2 - HAVING Filter Job Groups | Analysis / Learning
-- The threshold of 1000 is illustrative, not a bank-approved business rule.
-- Observed: 10 groups; student (875) and unknown (330) excluded from results only.
SELECT
    job,
    COUNT(*) AS total_records
FROM public.bank_marketing
GROUP BY job
HAVING COUNT(*) > 1000
ORDER BY total_records DESC;

-- M3.2 - CASE Age Segmentation | Learning
-- Illustrative age thresholds, not approved targeting segments.
-- Assumes valid non-null ages as in the inspected source data.
SELECT
    age,
    CASE
        WHEN age < 30 THEN 'Young Adults'
        WHEN age < 45 THEN 'Adults'
        WHEN age < 60 THEN 'Middle-aged'
        ELSE 'Seniors'
    END AS age_group
FROM public.bank_marketing
LIMIT 10;

-- M3.2 - Overall Campaign KPIs | Business Analysis
-- Observed: 41188 records, 4640 subscriptions, 11.27 percent conversion.
-- Denominator: all records in the table, not all bank customers.
SELECT
    COUNT(*) AS total_records,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)
        AS total_subscriptions,
    ROUND(
        100.0 * SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS conversion_rate
FROM public.bank_marketing;

-- ============================================================
-- M3.3 - Advanced SQL
-- ============================================================
-- M3.3 - CTE Contact Channel Analysis | Business Analysis
-- Observed: cellular 26144 / 3853 positive / 14.74%;
-- telephone 15044 / 787 positive / 5.23%.
-- Denominator: all records within each contact channel.
WITH channel_summary AS (
    SELECT
        contact,
        COUNT(*) AS total_records,
        SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)
            AS total_subscriptions
    FROM public.bank_marketing
    GROUP BY contact
)
SELECT
    contact,
    total_records,
    total_subscriptions,
    ROUND(
        100.0 * total_subscriptions / total_records, 2
    ) AS conversion_rate
FROM channel_summary;

-- M3.3 - Window Function Job Ranking | Business Analysis
-- Observed: student 31.43% (rank 1), retired 25.23% (rank 2).
-- Rank is based on rounded rates. Ties receive the same rank.
-- Denominator: records within each job category. Not a targeting recommendation.
WITH job_summary AS (
    SELECT
        job,
        COUNT(*) AS total_records,
        ROUND(
            100.0 * SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)
            / COUNT(*), 2
        ) AS conversion_rate
    FROM public.bank_marketing
    GROUP BY job
)
SELECT
    job,
    total_records,
    conversion_rate,
    RANK() OVER (
        ORDER BY conversion_rate DESC
    ) AS job_rank
FROM job_summary
ORDER BY job_rank;

-- M3.3 - INNER JOIN Practice | Learning only
-- Fictional data, isolated from the real dataset (which has no unique customer ID).
-- No persistent tables are created. Only matching IDs are returned.
WITH customers AS (
    SELECT *
    FROM (VALUES
        (1, 'Ahmad'),
        (2, 'Sara'),
        (3, 'Noor')
    ) AS t(customer_id, name)
),
subscriptions AS (
    SELECT *
    FROM (VALUES
        (1, 'yes'),
        (2, 'no'),
        (3, 'yes')
    ) AS t(customer_id, status)
)
SELECT
    c.customer_id,
    c.name,
    s.status
FROM customers AS c
INNER JOIN subscriptions AS s
    ON c.customer_id = s.customer_id;

-- ============================================================
-- M3.4 - SQL Validation & Documentation
-- ============================================================
-- M3.4 - Previous Campaign Performance | Business Analysis
-- Observed (records / positive / rate): success 1373 / 894 / 65.11%;
-- failure 4252 / 605 / 14.23%; nonexistent 35563 / 3141 / 8.83%.
-- Denominator: all records within each previous-outcome group.
SELECT
    poutcome,
    COUNT(*) AS total_records,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)
        AS total_subscriptions,
    ROUND(
        100.0 * SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS conversion_rate
FROM public.bank_marketing
GROUP BY poutcome
ORDER BY conversion_rate DESC;

-- M3.4 - Monthly Campaign Performance | Business Analysis
-- Observed: 10 month labels, pooled across historical years.
-- January and February absent, not zero conversion. No seasonality or causality claim.
-- Denominator: all records within each observed month label.
SELECT
    month,
    COUNT(*) AS total_records,
    SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)
        AS total_subscriptions,
    ROUND(
        100.0 * SUM(CASE WHEN y = 'yes' THEN 1 ELSE 0 END)
        / COUNT(*), 2
    ) AS conversion_rate
FROM public.bank_marketing
GROUP BY month
ORDER BY conversion_rate DESC;

-- Validation scope: reported row count, outcome counts, schema, job counts,
-- and overall/channel/job/previous-outcome/month conversion rates match Python.
-- No full cell-by-cell database-to-CSV comparison was performed.
-- The compiled file preserves the individual queries reported as executed;
-- it has not itself been executed against the live Supabase database.
