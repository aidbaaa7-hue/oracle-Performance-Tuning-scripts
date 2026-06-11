SET PAGESIZE 200
SET LINESIZE 320
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 44_historical_db_response_metrics_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT days_back NUMBER DEFAULT 7 PROMPT 'Enter days to analyze [7]: '
DEFINE p_days_back = '&&days_back'
UNDEFINE days_back

COLUMN begin_time FORMAT A19 HEADING 'BEGIN_TIME'
COLUMN end_time FORMAT A19 HEADING 'END_TIME'
COLUMN instance_number FORMAT 9999 HEADING 'INST'
COLUMN db_time_per_sec FORMAT 999,999,999.99 HEADING 'DB_TIME/S'
COLUMN sql_resp_ms FORMAT 999,999,999.99 HEADING 'SQL_RESP_MS'
COLUMN execs_per_sec FORMAT 999,999,999.99 HEADING 'EXECS/S'
COLUMN user_calls_per_sec FORMAT 999,999,999.99 HEADING 'USER_CALLS/S'
COLUMN avg_active_sessions FORMAT 999,999,999.99 HEADING 'AAS'
COLUMN db_cpu_ratio FORMAT 999.99 HEADING 'CPU%'
COLUMN db_wait_ratio FORMAT 999.99 HEADING 'WAIT%'

SELECT
    TO_CHAR(s.begin_time, 'YYYY-MM-DD HH24:MI:SS') begin_time,
    TO_CHAR(s.end_time, 'YYYY-MM-DD HH24:MI:SS') end_time,
    s.instance_number,
    MAX(CASE WHEN s.metric_name = 'Database Time Per Sec' THEN s.average END) db_time_per_sec,
    MAX(CASE WHEN s.metric_name = 'SQL Service Response Time' THEN s.average END) sql_resp_ms,
    MAX(CASE WHEN s.metric_name = 'Executions Per Sec' THEN s.average END) execs_per_sec,
    MAX(CASE WHEN s.metric_name = 'User Calls Per Sec' THEN s.average END) user_calls_per_sec,
    MAX(CASE WHEN s.metric_name = 'Average Active Sessions' THEN s.average END) avg_active_sessions,
    MAX(CASE WHEN s.metric_name = 'Database CPU Time Ratio' THEN s.average END) db_cpu_ratio,
    MAX(CASE WHEN s.metric_name = 'Database Wait Time Ratio' THEN s.average END) db_wait_ratio
FROM
    dba_hist_sysmetric_summary s
WHERE
    s.begin_time > SYSDATE - TO_NUMBER('&&p_days_back')
    AND s.metric_name IN (
        'Database Time Per Sec',
        'SQL Service Response Time',
        'Executions Per Sec',
        'User Calls Per Sec',
        'Average Active Sessions',
        'Database CPU Time Ratio',
        'Database Wait Time Ratio'
    )
GROUP BY
    s.begin_time,
    s.end_time,
    s.instance_number
ORDER BY
    s.begin_time DESC,
    s.instance_number;

UNDEFINE p_days_back
