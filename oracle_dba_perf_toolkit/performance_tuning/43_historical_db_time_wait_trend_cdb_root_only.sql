SET PAGESIZE 200
SET LINESIZE 320
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 43_historical_db_time_wait_trend_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT days_back NUMBER DEFAULT 7 PROMPT 'Enter days to analyze [7]: '
DEFINE p_days_back = '&&days_back'
UNDEFINE days_back

COLUMN begin_time FORMAT A19 HEADING 'BEGIN_TIME'
COLUMN end_time FORMAT A19 HEADING 'END_TIME'
COLUMN instance_number FORMAT 9999 HEADING 'INST'
COLUMN db_time_sec FORMAT 999,999,999,999.99 HEADING 'DB_TIME_S'
COLUMN db_cpu_sec FORMAT 999,999,999,999.99 HEADING 'DB_CPU_S'
COLUMN db_wait_sec FORMAT 999,999,999,999.99 HEADING 'DB_WAIT_S'
COLUMN db_time_per_sec FORMAT 999,999,999.99 HEADING 'DB_TIME/S'
COLUMN db_wait_pct FORMAT 999.99 HEADING 'DB_WAIT%'

WITH tm AS (
    SELECT
        s.dbid,
        s.instance_number,
        s.snap_id,
        MAX(CASE WHEN s.stat_name = 'DB time' THEN s.value END) db_time,
        MAX(CASE WHEN s.stat_name = 'DB CPU' THEN s.value END) db_cpu
    FROM
        dba_hist_sys_time_model s
    GROUP BY
        s.dbid,
        s.instance_number,
        s.snap_id
),
delta_tm AS (
    SELECT
        t.dbid,
        t.instance_number,
        t.snap_id,
        t.db_time - LAG(t.db_time) OVER (PARTITION BY t.dbid, t.instance_number ORDER BY t.snap_id) db_time_delta,
        t.db_cpu - LAG(t.db_cpu) OVER (PARTITION BY t.dbid, t.instance_number ORDER BY t.snap_id) db_cpu_delta
    FROM
        tm t
)
SELECT
    TO_CHAR(sn.begin_interval_time, 'YYYY-MM-DD HH24:MI:SS') begin_time,
    TO_CHAR(sn.end_interval_time, 'YYYY-MM-DD HH24:MI:SS') end_time,
    d.instance_number,
    ROUND(d.db_time_delta / 1000000, 2) db_time_sec,
    ROUND(d.db_cpu_delta / 1000000, 2) db_cpu_sec,
    ROUND((d.db_time_delta - d.db_cpu_delta) / 1000000, 2) db_wait_sec,
    ROUND(
        (d.db_time_delta / 1000000) /
        NULLIF(
            EXTRACT(DAY FROM (sn.end_interval_time - sn.begin_interval_time)) * 86400
            + EXTRACT(HOUR FROM (sn.end_interval_time - sn.begin_interval_time)) * 3600
            + EXTRACT(MINUTE FROM (sn.end_interval_time - sn.begin_interval_time)) * 60
            + EXTRACT(SECOND FROM (sn.end_interval_time - sn.begin_interval_time)),
            0
        ),
        2
    ) db_time_per_sec,
    ROUND((d.db_time_delta - d.db_cpu_delta) * 100 / NULLIF(d.db_time_delta, 0), 2) db_wait_pct
FROM
    delta_tm d
    JOIN dba_hist_snapshot sn
      ON sn.dbid = d.dbid
     AND sn.instance_number = d.instance_number
     AND sn.snap_id = d.snap_id
WHERE
    sn.begin_interval_time > SYSDATE - TO_NUMBER('&&p_days_back')
    AND d.db_time_delta IS NOT NULL
ORDER BY
    sn.begin_interval_time DESC,
    d.instance_number;

UNDEFINE p_days_back
