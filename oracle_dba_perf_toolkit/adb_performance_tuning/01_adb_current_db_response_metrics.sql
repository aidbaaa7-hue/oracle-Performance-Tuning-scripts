SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN db_time_per_sec FORMAT 999,999,999.99 HEADING 'DB_TIME/S'
COLUMN sql_resp_ms FORMAT 999,999,999.99 HEADING 'SQL_RESP_MS'
COLUMN execs_per_sec FORMAT 999,999,999.99 HEADING 'EXECS/S'
COLUMN user_calls_per_sec FORMAT 999,999,999.99 HEADING 'USER_CALLS/S'
COLUMN avg_active_sessions FORMAT 999,999,999.99 HEADING 'AAS'
COLUMN db_cpu_ratio FORMAT 999.99 HEADING 'CPU%'
COLUMN db_wait_ratio FORMAT 999.99 HEADING 'WAIT%'

SELECT
    MAX(CASE WHEN metric_name = 'Database Time Per Sec' THEN value END) db_time_per_sec,
    MAX(CASE WHEN metric_name = 'SQL Service Response Time' THEN value END) sql_resp_ms,
    MAX(CASE WHEN metric_name = 'Executions Per Sec' THEN value END) execs_per_sec,
    MAX(CASE WHEN metric_name = 'User Calls Per Sec' THEN value END) user_calls_per_sec,
    MAX(CASE WHEN metric_name = 'Average Active Sessions' THEN value END) avg_active_sessions,
    MAX(CASE WHEN metric_name = 'Database CPU Time Ratio' THEN value END) db_cpu_ratio,
    MAX(CASE WHEN metric_name = 'Database Wait Time Ratio' THEN value END) db_wait_ratio
FROM
    v$sysmetric
WHERE
    group_id = 2
    AND metric_name IN (
        'Database Time Per Sec',
        'SQL Service Response Time',
        'Executions Per Sec',
        'User Calls Per Sec',
        'Average Active Sessions',
        'Database CPU Time Ratio',
        'Database Wait Time Ratio'
    );
