SET PAGESIZE 200
SET LINESIZE 220
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN wait_class FORMAT A20
COLUMN event FORMAT A45
COLUMN samples FORMAT 999,999,999
COLUMN pct FORMAT 999.99

WITH x AS (
    SELECT
        wait_class,
        event,
        COUNT(*) samples
    FROM
        gv$active_session_history
    WHERE
        sample_time > SYSDATE - 1 / 24
    GROUP BY
        wait_class,
        event
)
SELECT
    wait_class,
    event,
    samples,
    ROUND(samples * 100 / SUM(samples) OVER (), 2) pct
FROM
    x
ORDER BY
    samples DESC;
