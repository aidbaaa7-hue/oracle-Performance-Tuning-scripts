SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 47_executive_summary_daily_checks_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

COLUMN check_name FORMAT A34 HEADING 'CHECK_NAME'
COLUMN metric_value FORMAT 999,999,999,999.99 HEADING 'METRIC_VALUE'
COLUMN unit FORMAT A12 HEADING 'UNIT'
COLUMN status FORMAT A8 HEADING 'STATUS'
COLUMN note FORMAT A90 HEADING 'NOTE'

WITH
sysm AS (
    SELECT
        SUM(CASE WHEN metric_name = 'Database Time Per Sec' THEN value END) db_time_per_sec,
        AVG(CASE WHEN metric_name = 'SQL Service Response Time' THEN value END) sql_resp_ms,
        AVG(CASE WHEN metric_name = 'Database Wait Time Ratio' THEN value END) db_wait_ratio,
        AVG(CASE WHEN metric_name = 'Database CPU Time Ratio' THEN value END) db_cpu_ratio,
        SUM(CASE WHEN metric_name = 'Executions Per Sec' THEN value END) execs_per_sec,
        SUM(CASE WHEN metric_name = 'User Calls Per Sec' THEN value END) user_calls_per_sec,
        SUM(CASE WHEN metric_name = 'Average Active Sessions' THEN value END) aas
    FROM
        gv$sysmetric
    WHERE
        group_id = 2
),
tempm AS (
    SELECT
        t.total_mb,
        NVL(u.used_mb, 0) used_mb,
        ROUND(NVL(u.used_mb, 0) * 100 / NULLIF(t.total_mb, 0), 2) used_pct
    FROM
        (SELECT SUM(bytes) / 1024 / 1024 total_mb FROM dba_temp_files) t
        CROSS JOIN (
            SELECT NVL(SUM(g.blocks * ts.block_size) / 1024 / 1024, 0) used_mb
            FROM gv$tempseg_usage g
            JOIN dba_tablespaces ts ON ts.tablespace_name = g.tablespace
        ) u
),
undom AS (
    SELECT
        ROUND(SUM(CASE WHEN status = 'ACTIVE' THEN bytes ELSE 0 END) / 1024 / 1024, 2) active_mb,
        ROUND(SUM(CASE WHEN status = 'UNEXPIRED' THEN bytes ELSE 0 END) / 1024 / 1024, 2) unexpired_mb,
        ROUND(SUM(CASE WHEN status = 'EXPIRED' THEN bytes ELSE 0 END) / 1024 / 1024, 2) expired_mb,
        ROUND((SUM(CASE WHEN status IN ('ACTIVE', 'UNEXPIRED') THEN bytes ELSE 0 END) * 100) /
              NULLIF(SUM(bytes), 0), 2) used_pct
    FROM
        dba_undo_extents
),
libm AS (
    SELECT
        ROUND(SUM(reloads) * 100 / NULLIF(SUM(pins), 0), 2) reload_pct,
        SUM(invalidations) invalidations
    FROM
        gv$librarycache
),
spm AS (
    SELECT
        SUM(request_failures) request_failures
    FROM
        gv$shared_pool_reserved
),
pgam AS (
    SELECT
        MAX(CASE WHEN name = 'over allocation count' THEN value END) over_alloc_count,
        MAX(CASE WHEN name = 'global memory bound' THEN value END) global_mem_bound_bytes
    FROM
        gv$pgastat
),
alertm AS (
    SELECT
        SUM(CASE WHEN message_text LIKE '%ORA-01555%' THEN 1 ELSE 0 END) ora1555_24h,
        SUM(CASE WHEN message_text LIKE '%ORA-04031%' THEN 1 ELSE 0 END) ora4031_24h,
        SUM(CASE WHEN message_text LIKE '%ORA-00060%' THEN 1 ELSE 0 END) ora00060_24h
    FROM
        v$diag_alert_ext
    WHERE
        originating_timestamp > SYSTIMESTAMP - NUMTODSINTERVAL(24, 'HOUR')
)
SELECT *
FROM (
    SELECT
        'DB_TIME_PER_SEC' check_name,
        ROUND(s.db_time_per_sec, 2) metric_value,
        'time/s' unit,
        CASE WHEN s.db_time_per_sec >= 20000 THEN 'RED'
             WHEN s.db_time_per_sec >= 8000 THEN 'YELLOW'
             ELSE 'GREEN' END status,
        'Higher means more DB time consumed per second across RAC.' note
    FROM sysm s

    UNION ALL

    SELECT
        'SQL_RESPONSE_TIME',
        ROUND(s.sql_resp_ms, 2),
        'ms',
        CASE WHEN s.sql_resp_ms >= 500 THEN 'RED'
             WHEN s.sql_resp_ms >= 100 THEN 'YELLOW'
             ELSE 'GREEN' END,
        'Average SQL service response time from sysmetric (60s group).'
    FROM sysm s

    UNION ALL

    SELECT
        'DB_WAIT_TIME_RATIO',
        ROUND(s.db_wait_ratio, 2),
        'percent',
        CASE WHEN s.db_wait_ratio >= 60 THEN 'RED'
             WHEN s.db_wait_ratio >= 40 THEN 'YELLOW'
             ELSE 'GREEN' END,
        'Percent of DB time spent waiting (not on CPU).'
    FROM sysm s

    UNION ALL

    SELECT
        'AVERAGE_ACTIVE_SESSIONS',
        ROUND(s.aas, 2),
        'sessions',
        CASE WHEN s.aas >= 32 THEN 'RED'
             WHEN s.aas >= 16 THEN 'YELLOW'
             ELSE 'GREEN' END,
        'Current average active sessions (sum across instances).'
    FROM sysm s

    UNION ALL

    SELECT
        'EXECUTIONS_PER_SEC',
        ROUND(s.execs_per_sec, 2),
        'exec/s',
        CASE WHEN s.execs_per_sec < 50 THEN 'YELLOW' ELSE 'GREEN' END,
        'Low throughput can indicate slowdown (context dependent).'
    FROM sysm s

    UNION ALL

    SELECT
        'TEMP_USED_PCT',
        ROUND(t.used_pct, 2),
        'percent',
        CASE WHEN t.used_pct >= 90 THEN 'RED'
             WHEN t.used_pct >= 75 THEN 'YELLOW'
             ELSE 'GREEN' END,
        'Current allocated TEMP usage from GV$TEMPSEG_USAGE.'
    FROM tempm t

    UNION ALL

    SELECT
        'UNDO_USED_PCT',
        ROUND(u.used_pct, 2),
        'percent',
        CASE WHEN u.used_pct >= 90 THEN 'RED'
             WHEN u.used_pct >= 75 THEN 'YELLOW'
             ELSE 'GREEN' END,
        'UNDO used = ACTIVE + UNEXPIRED from DBA_UNDO_EXTENTS.'
    FROM undom u

    UNION ALL

    SELECT
        'LIBCACHE_RELOAD_PCT',
        ROUND(l.reload_pct, 2),
        'percent',
        CASE WHEN l.reload_pct >= 5 THEN 'RED'
             WHEN l.reload_pct >= 1 THEN 'YELLOW'
             ELSE 'GREEN' END,
        'High reload% suggests shared pool/library cache pressure.'
    FROM libm l

    UNION ALL

    SELECT
        'SHARED_POOL_REQ_FAILURES',
        NVL(s.request_failures, 0),
        'count',
        CASE WHEN NVL(s.request_failures, 0) >= 10 THEN 'RED'
             WHEN NVL(s.request_failures, 0) > 0 THEN 'YELLOW'
             ELSE 'GREEN' END,
        'Request failures in GV$SHARED_POOL_RESERVED.'
    FROM spm s

    UNION ALL

    SELECT
        'PGA_OVER_ALLOC_COUNT',
        NVL(p.over_alloc_count, 0),
        'count',
        CASE WHEN NVL(p.over_alloc_count, 0) >= 50 THEN 'RED'
             WHEN NVL(p.over_alloc_count, 0) > 0 THEN 'YELLOW'
             ELSE 'GREEN' END,
        'Non-zero means PGA target was exceeded at some point.'
    FROM pgam p

    UNION ALL

    SELECT
        'ORA-01555_LAST_24H',
        NVL(a.ora1555_24h, 0),
        'count',
        CASE WHEN NVL(a.ora1555_24h, 0) >= 5 THEN 'RED'
             WHEN NVL(a.ora1555_24h, 0) > 0 THEN 'YELLOW'
             ELSE 'GREEN' END,
        'Snapshot too old incidents from local alert log in last 24h.'
    FROM alertm a

    UNION ALL

    SELECT
        'ORA-04031_LAST_24H',
        NVL(a.ora4031_24h, 0),
        'count',
        CASE WHEN NVL(a.ora4031_24h, 0) > 0 THEN 'RED' ELSE 'GREEN' END,
        'Shared pool memory errors from local alert log in last 24h.'
    FROM alertm a

    UNION ALL

    SELECT
        'ORA-00060_LAST_24H',
        NVL(a.ora00060_24h, 0),
        'count',
        CASE WHEN NVL(a.ora00060_24h, 0) >= 3 THEN 'RED'
             WHEN NVL(a.ora00060_24h, 0) > 0 THEN 'YELLOW'
             ELSE 'GREEN' END,
        'Deadlock incidents from local alert log in last 24h.'
    FROM alertm a
)
ORDER BY
    CASE status WHEN 'RED' THEN 1 WHEN 'YELLOW' THEN 2 ELSE 3 END,
    check_name;
