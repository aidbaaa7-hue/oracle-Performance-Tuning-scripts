SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

ACCEPT days_back NUMBER DEFAULT 1 PROMPT 'Enter days to analyze [1]: '

COLUMN sql_id FORMAT A13
COLUMN executions FORMAT 999,999,999,999
COLUMN elapsed_sec FORMAT 999,999,999,999.99
COLUMN avg_elapsed_ms FORMAT 999,999,999.99
COLUMN sql_text FORMAT A120

SELECT *
FROM (
    SELECT
        s.sql_id,
        SUM(s.executions_delta) executions,
        ROUND(SUM(s.elapsed_time_delta) / 1000000, 2) elapsed_sec,
        ROUND((SUM(s.elapsed_time_delta) / NULLIF(SUM(s.executions_delta), 0)) / 1000, 2) avg_elapsed_ms,
        MAX(DBMS_LOB.SUBSTR(t.sql_text, 120, 1)) sql_text
    FROM
        dba_hist_sqlstat s
        JOIN dba_hist_snapshot sn
          ON sn.snap_id = s.snap_id
         AND sn.dbid = s.dbid
         AND sn.instance_number = s.instance_number
        JOIN dba_hist_sqltext t
          ON t.dbid = s.dbid
         AND t.sql_id = s.sql_id
    WHERE
        sn.begin_interval_time > SYSDATE - NVL(&days_back, 1)
    GROUP BY
        s.sql_id
    ORDER BY
        elapsed_sec DESC
)
WHERE ROWNUM <= 30;
