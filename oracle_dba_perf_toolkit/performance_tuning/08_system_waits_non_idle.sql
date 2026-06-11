SET PAGESIZE 200
SET LINESIZE 240
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN wait_class FORMAT A18
COLUMN event FORMAT A45
COLUMN total_waits FORMAT 999,999,999,999
COLUMN time_waited_sec FORMAT 999,999,999,999.99
COLUMN avg_wait_ms FORMAT 999,999,999.99

SELECT
    wait_class,
    event,
    SUM(total_waits) total_waits,
    ROUND(SUM(time_waited_micro) / 1000000, 2) time_waited_sec,
    ROUND(SUM(time_waited_micro) / NULLIF(SUM(total_waits), 0) / 1000, 2) avg_wait_ms
FROM
    gv$system_event
WHERE
    wait_class <> 'Idle'
GROUP BY
    wait_class,
    event
ORDER BY
    SUM(time_waited_micro) DESC;
