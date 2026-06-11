SET PAGESIZE 200
SET LINESIZE 240
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

ACCEPT days_back NUMBER DEFAULT 7 PROMPT 'Enter days to analyze [7]: '

COLUMN sql_id FORMAT A13
COLUMN plan_versions FORMAT 999,999
COLUMN executions FORMAT 999,999,999,999
COLUMN elapsed_sec FORMAT 999,999,999,999.99

SELECT
    s.sql_id,
    COUNT(DISTINCT s.plan_hash_value) plan_versions,
    SUM(s.executions_delta) executions,
    ROUND(SUM(s.elapsed_time_delta) / 1000000, 2) elapsed_sec
FROM
    dba_hist_sqlstat s
    JOIN dba_hist_snapshot sn
      ON sn.snap_id = s.snap_id
     AND sn.dbid = s.dbid
     AND sn.instance_number = s.instance_number
WHERE
    sn.begin_interval_time > SYSDATE - NVL(&days_back, 7)
GROUP BY
    s.sql_id
HAVING
    COUNT(DISTINCT s.plan_hash_value) > 1
ORDER BY
    elapsed_sec DESC;
