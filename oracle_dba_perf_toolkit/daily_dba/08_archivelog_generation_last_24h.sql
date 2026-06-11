SET PAGESIZE 200
SET LINESIZE 240
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN thread# FORMAT 9999 HEADING 'THR'
COLUMN hour_slot FORMAT A16
COLUMN log_count FORMAT 999,999
COLUMN generated_mb FORMAT 999,999,999.99

SELECT
    inst_id,
    thread#,
    TO_CHAR(first_time, 'YYYY-MM-DD HH24') hour_slot,
    COUNT(*) log_count,
    ROUND(SUM(blocks * block_size) / 1024 / 1024, 2) generated_mb
FROM
    gv$archived_log
WHERE
    first_time > SYSDATE - 1
GROUP BY
    inst_id,
    thread#,
    TO_CHAR(first_time, 'YYYY-MM-DD HH24')
ORDER BY
    hour_slot,
    inst_id,
    thread#;
