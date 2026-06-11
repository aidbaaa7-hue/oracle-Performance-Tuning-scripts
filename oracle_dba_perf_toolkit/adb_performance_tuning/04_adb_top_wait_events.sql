SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN wait_class FORMAT A20
COLUMN event FORMAT A55
COLUMN total_waits FORMAT 999,999,999,999
COLUMN time_waited_sec FORMAT 999,999,999,999.99
COLUMN avg_wait_ms FORMAT 999,999,999.99

SELECT
    wait_class,
    event,
    total_waits,
    ROUND(time_waited_micro / 1000000, 2) time_waited_sec,
    ROUND(time_waited_micro / NULLIF(total_waits, 0) / 1000, 2) avg_wait_ms
FROM
    v$system_event
WHERE
    wait_class <> 'Idle'
ORDER BY
    time_waited_micro DESC;
