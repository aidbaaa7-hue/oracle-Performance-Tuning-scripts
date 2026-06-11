SET PAGESIZE 200
SET LINESIZE 300
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN event FORMAT A60
COLUMN total_waits FORMAT 999,999,999,999
COLUMN time_waited_s FORMAT 999,999,999,999.99
COLUMN avg_wait_ms FORMAT 999,999,999.99

SELECT
    inst_id,
    event,
    total_waits,
    ROUND(time_waited_micro / 1000000, 2) time_waited_s,
    ROUND(time_waited_micro / NULLIF(total_waits, 0) / 1000, 2) avg_wait_ms
FROM
    gv$system_event
WHERE
    event LIKE 'cell%'
ORDER BY
    time_waited_micro DESC,
    inst_id;
