SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN check_name FORMAT A34
COLUMN metric_value FORMAT 999,999,999,999.99
COLUMN unit FORMAT A12
COLUMN status FORMAT A8
COLUMN note FORMAT A80

WITH s AS (
    SELECT
        MAX(CASE WHEN metric_name = 'Database Time Per Sec' THEN value END) db_time_per_sec,
        MAX(CASE WHEN metric_name = 'SQL Service Response Time' THEN value END) sql_resp_ms,
        MAX(CASE WHEN metric_name = 'Database Wait Time Ratio' THEN value END) db_wait_pct,
        MAX(CASE WHEN metric_name = 'Average Active Sessions' THEN value END) aas,
        MAX(CASE WHEN metric_name = 'Executions Per Sec' THEN value END) execs_per_sec
    FROM v$sysmetric
    WHERE group_id = 2
),
t AS (
    SELECT
        ROUND(NVL(SUM(g.blocks * ts.block_size) / 1024 / 1024, 0), 2) temp_used_mb
    FROM v$tempseg_usage g
    JOIN dba_tablespaces ts ON ts.tablespace_name = g.tablespace
),
a AS (
    SELECT
        SUM(CASE WHEN message_text LIKE '%ORA-01555%' THEN 1 ELSE 0 END) ora1555_24h,
        SUM(CASE WHEN message_text LIKE '%ORA-04031%' THEN 1 ELSE 0 END) ora4031_24h,
        SUM(CASE WHEN message_text LIKE '%ORA-00060%' THEN 1 ELSE 0 END) ora00060_24h
    FROM v$diag_alert_ext
    WHERE originating_timestamp > SYSTIMESTAMP - NUMTODSINTERVAL(24, 'HOUR')
)
SELECT * FROM (
    SELECT 'DB_TIME_PER_SEC' check_name, s.db_time_per_sec metric_value, 'time/s' unit,
           CASE WHEN s.db_time_per_sec >= 8000 THEN 'RED' WHEN s.db_time_per_sec >= 3000 THEN 'YELLOW' ELSE 'GREEN' END status,
           'Current DB time per second.' note
    FROM s
    UNION ALL
    SELECT 'SQL_RESPONSE_TIME', s.sql_resp_ms, 'ms',
           CASE WHEN s.sql_resp_ms >= 500 THEN 'RED' WHEN s.sql_resp_ms >= 100 THEN 'YELLOW' ELSE 'GREEN' END,
           'Current SQL service response time.'
    FROM s
    UNION ALL
    SELECT 'DB_WAIT_PCT', s.db_wait_pct, 'percent',
           CASE WHEN s.db_wait_pct >= 60 THEN 'RED' WHEN s.db_wait_pct >= 40 THEN 'YELLOW' ELSE 'GREEN' END,
           'Percent of time spent in waits.'
    FROM s
    UNION ALL
    SELECT 'AVERAGE_ACTIVE_SESSIONS', s.aas, 'sessions',
           CASE WHEN s.aas >= 16 THEN 'RED' WHEN s.aas >= 8 THEN 'YELLOW' ELSE 'GREEN' END,
           'Current active session pressure.'
    FROM s
    UNION ALL
    SELECT 'TEMP_USED_MB', t.temp_used_mb, 'MB',
           CASE WHEN t.temp_used_mb >= 10240 THEN 'YELLOW' ELSE 'GREEN' END,
           'Current temp allocation in active work.'
    FROM t
    UNION ALL
    SELECT 'ORA-01555_LAST_24H', NVL(a.ora1555_24h,0), 'count',
           CASE WHEN NVL(a.ora1555_24h,0) > 0 THEN 'YELLOW' ELSE 'GREEN' END,
           'Snapshot too old errors in last 24h.'
    FROM a
    UNION ALL
    SELECT 'ORA-04031_LAST_24H', NVL(a.ora4031_24h,0), 'count',
           CASE WHEN NVL(a.ora4031_24h,0) > 0 THEN 'RED' ELSE 'GREEN' END,
           'Shared pool memory errors in last 24h.'
    FROM a
    UNION ALL
    SELECT 'ORA-00060_LAST_24H', NVL(a.ora00060_24h,0), 'count',
           CASE WHEN NVL(a.ora00060_24h,0) > 0 THEN 'YELLOW' ELSE 'GREEN' END,
           'Deadlock errors in last 24h.'
    FROM a
)
ORDER BY CASE status WHEN 'RED' THEN 1 WHEN 'YELLOW' THEN 2 ELSE 3 END, check_name;
