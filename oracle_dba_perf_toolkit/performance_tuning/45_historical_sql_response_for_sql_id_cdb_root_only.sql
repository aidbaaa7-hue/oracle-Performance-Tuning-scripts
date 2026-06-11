SET PAGESIZE 200
SET LINESIZE 320
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 45_historical_sql_response_for_sql_id_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT sql_id CHAR PROMPT 'Enter SQL_ID: '
ACCEPT days_back NUMBER DEFAULT 7 PROMPT 'Enter days to analyze [7]: '
DEFINE p_sql_id = '&&sql_id'
DEFINE p_days_back = '&&days_back'
UNDEFINE sql_id
UNDEFINE days_back

COLUMN begin_time FORMAT A19 HEADING 'BEGIN_TIME'
COLUMN end_time FORMAT A19 HEADING 'END_TIME'
COLUMN instance_number FORMAT 9999 HEADING 'INST'
COLUMN plan_hash_value FORMAT 9999999999999 HEADING 'PLAN_HASH'
COLUMN executions_delta FORMAT 999,999,999,999 HEADING 'EXECS'
COLUMN avg_elapsed_ms FORMAT 999,999,999.99 HEADING 'AVG_ELAP_MS'
COLUMN avg_cpu_ms FORMAT 999,999,999.99 HEADING 'AVG_CPU_MS'
COLUMN avg_iowait_ms FORMAT 999,999,999.99 HEADING 'AVG_IO_MS'
COLUMN rows_per_exec FORMAT 999,999,999.99 HEADING 'ROWS/EXEC'

SELECT
    TO_CHAR(sn.begin_interval_time, 'YYYY-MM-DD HH24:MI:SS') begin_time,
    TO_CHAR(sn.end_interval_time, 'YYYY-MM-DD HH24:MI:SS') end_time,
    st.instance_number,
    st.plan_hash_value,
    st.executions_delta,
    ROUND((st.elapsed_time_delta / NULLIF(st.executions_delta, 0)) / 1000, 2) avg_elapsed_ms,
    ROUND((st.cpu_time_delta / NULLIF(st.executions_delta, 0)) / 1000, 2) avg_cpu_ms,
    ROUND((st.iowait_delta / NULLIF(st.executions_delta, 0)) / 1000, 2) avg_iowait_ms,
    ROUND(st.rows_processed_delta / NULLIF(st.executions_delta, 0), 2) rows_per_exec
FROM
    dba_hist_sqlstat st
    JOIN dba_hist_snapshot sn
      ON sn.dbid = st.dbid
     AND sn.instance_number = st.instance_number
     AND sn.snap_id = st.snap_id
WHERE
    st.sql_id = '&&p_sql_id'
    AND sn.begin_interval_time > SYSDATE - TO_NUMBER('&&p_days_back')
    AND st.executions_delta > 0
ORDER BY
    sn.begin_interval_time DESC,
    st.instance_number,
    st.plan_hash_value;

UNDEFINE p_sql_id
UNDEFINE p_days_back
