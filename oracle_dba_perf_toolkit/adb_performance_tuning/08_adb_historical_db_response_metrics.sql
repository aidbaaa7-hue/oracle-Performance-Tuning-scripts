SET PAGESIZE 200
SET LINESIZE 300
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT Requires AWR access in ADB (DBA_HIST_SYSMETRIC_SUMMARY).

ACCEPT days_back NUMBER DEFAULT 7 PROMPT 'Enter days to analyze [7]: '
DEFINE p_days_back = '&&days_back'
UNDEFINE days_back

COLUMN begin_time FORMAT A19
COLUMN end_time FORMAT A19
COLUMN db_time_per_sec FORMAT 999,999,999.99 HEADING 'DB_TIME/S'
COLUMN sql_resp_ms FORMAT 999,999,999.99 HEADING 'SQL_RESP_MS'
COLUMN execs_per_sec FORMAT 999,999,999.99 HEADING 'EXECS/S'
COLUMN avg_active_sessions FORMAT 999,999,999.99 HEADING 'AAS'

SELECT
    TO_CHAR(begin_time, 'YYYY-MM-DD HH24:MI:SS') begin_time,
    TO_CHAR(end_time, 'YYYY-MM-DD HH24:MI:SS') end_time,
    MAX(CASE WHEN metric_name = 'Database Time Per Sec' THEN average END) db_time_per_sec,
    MAX(CASE WHEN metric_name = 'SQL Service Response Time' THEN average END) sql_resp_ms,
    MAX(CASE WHEN metric_name = 'Executions Per Sec' THEN average END) execs_per_sec,
    MAX(CASE WHEN metric_name = 'Average Active Sessions' THEN average END) avg_active_sessions
FROM
    dba_hist_sysmetric_summary
WHERE
    begin_time > SYSDATE - TO_NUMBER('&&p_days_back')
    AND metric_name IN (
        'Database Time Per Sec',
        'SQL Service Response Time',
        'Executions Per Sec',
        'Average Active Sessions'
    )
GROUP BY
    begin_time,
    end_time
ORDER BY
    begin_time DESC;

UNDEFINE p_days_back
