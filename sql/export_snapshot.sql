-- Read-only export of graded stock predictions (PostgreSQL).
-- Run on a read-only connection; dimension tables are pulled for the ids in this sample.
WITH scored AS (
  SELECT p.id, p.forecaster_id, UPPER(p.ticker) AS ticker, p.direction,
         p.prediction_date::date AS prediction_date,
         COALESCE(p.evaluation_date::date,
                  p.prediction_date::date + COALESCE(p.window_days, 90)) AS evaluation_date,
         COALESCE(p.window_days, 90) AS window_days,
         CASE WHEN p.outcome IN ('hit', 'correct') THEN 'hit'
              WHEN p.outcome = 'near' THEN 'near'
              ELSE 'miss' END AS outcome
  FROM predictions p
  WHERE p.outcome IN ('hit', 'correct', 'near', 'miss', 'incorrect')
    AND p.direction IN ('bullish', 'bearish')
    AND p.prediction_date >= '2023-01-01'
    -- plus the site's visibility rules: hedged, hypothetical and reported-speech calls are excluded
),
eligible AS (
  SELECT forecaster_id
  FROM scored
  GROUP BY forecaster_id
  HAVING COUNT(*) >= 35          -- same minimum as the public leaderboard
)
SELECT s.*
FROM scored s
JOIN eligible e USING (forecaster_id)
ORDER BY md5(s.id::text)         -- repeatable random sample
LIMIT 25000;
