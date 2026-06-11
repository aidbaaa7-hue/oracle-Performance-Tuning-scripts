SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

ACCEPT mins_back NUMBER DEFAULT 60 PROMPT 'Analyze last minutes [60]: '
DEFINE p_mins_back = '&&mins_back'
UNDEFINE mins_back

COLUMN wait_class FORMAT A20
COLUMN event FORMAT A50
COLUMN samples FORMAT 999,999,999,999
COLUMN on_cpu_samples FORMAT 999,999,999,999
COLUMN pct FORMAT 999.99

WITH x AS (
    SELECT
        wait_class,
        NVL(event, 'ON CPU') event,
        COUNT(*) samples,
        SUM(CASE WHEN session_state = 'ON CPU' THEN 1 ELSE 0 END) on_cpu_samples
    FROM
        v$active_session_history
    WHERE
        sample_time > SYSDATE - (TO_NUMBER('&&p_mins_back') / 1440)
    GROUP BY
        wait_class,
        NVL(event, 'ON CPU')
)
SELECT
    wait_class,
    event,
    samples,
    on_cpu_samples,
    ROUND(samples * 100 / SUM(samples) OVER (), 2) pct
FROM
    x
ORDER BY
    samples DESC;

UNDEFINE p_mins_back
