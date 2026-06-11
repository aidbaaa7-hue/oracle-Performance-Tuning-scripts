SET PAGESIZE 200
SET LINESIZE 320
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 56_sqlplus_cpu_iowait_iops_narrowdown_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT p_hours_back NUMBER DEFAULT 24 PROMPT 'Analyze last N hours [24]: '
DEFINE hours_back = '&&p_hours_back'
UNDEFINE p_hours_back

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN begin_time FORMAT A19 HEADING 'BEGIN_TIME'
COLUMN end_time FORMAT A19 HEADING 'END_TIME'
COLUMN read_iops FORMAT 999,999,999.99 HEADING 'READ_IOPS'
COLUMN write_iops FORMAT 999,999,999.99 HEADING 'WRITE_IOPS'
COLUMN total_iops FORMAT 999,999,999.99 HEADING 'TOTAL_IOPS'
COLUMN read_mb_s FORMAT 999,999,999.99 HEADING 'READ_MB/S'
COLUMN write_mb_s FORMAT 999,999,999.99 HEADING 'WRITE_MB/S'
COLUMN total_mb_s FORMAT 999,999,999.99 HEADING 'TOTAL_MB/S'
COLUMN host_cpu_pct FORMAT 999.99 HEADING 'HOST_CPU%'
COLUMN db_cpu_pct FORMAT 999.99 HEADING 'DB_CPU%'
COLUMN db_wait_pct FORMAT 999.99 HEADING 'DB_WAIT%'
COLUMN iowait_pct_since_start FORMAT 999.99 HEADING 'IOWAIT%_SINCE_START'
COLUMN iowait_pct_interval FORMAT 999.99 HEADING 'IOWAIT%_INTERVAL'
COLUMN filetype_name FORMAT A16 HEADING 'FILETYPE'
COLUMN avg_read_ms FORMAT 999,999,999.99 HEADING 'AVG_READ_MS'
COLUMN avg_write_ms FORMAT 999,999,999.99 HEADING 'AVG_WRITE_MS'
COLUMN reads FORMAT 999,999,999,999 HEADING 'READS'
COLUMN writes FORMAT 999,999,999,999 HEADING 'WRITES'
COLUMN file_name FORMAT A85 HEADING 'FILE_NAME'

PROMPT
PROMPT ===== 1) Current node-level CPU + IOPS view (from GV$SYSMETRIC, 1-min window) =====
WITH m AS (
    SELECT
        inst_id,
        MAX(CASE WHEN metric_name = 'Physical Read Total IO Requests Per Sec' THEN value END) read_iops,
        MAX(CASE WHEN metric_name = 'Physical Write Total IO Requests Per Sec' THEN value END) write_iops,
        MAX(CASE WHEN metric_name = 'Physical Read Total Bytes Per Sec' THEN value END) read_bps,
        MAX(CASE WHEN metric_name = 'Physical Write Total Bytes Per Sec' THEN value END) write_bps,
        MAX(CASE WHEN metric_name = 'Host CPU Utilization (%)' THEN value END) host_cpu_pct,
        MAX(CASE WHEN metric_name = 'Database CPU Time Ratio' THEN value END) db_cpu_pct,
        MAX(CASE WHEN metric_name = 'Database Wait Time Ratio' THEN value END) db_wait_pct
    FROM
        gv$sysmetric
    WHERE
        group_id = 2
        AND metric_name IN (
            'Physical Read Total IO Requests Per Sec',
            'Physical Write Total IO Requests Per Sec',
            'Physical Read Total Bytes Per Sec',
            'Physical Write Total Bytes Per Sec',
            'Host CPU Utilization (%)',
            'Database CPU Time Ratio',
            'Database Wait Time Ratio'
        )
    GROUP BY
        inst_id
),
o AS (
    SELECT
        inst_id,
        MAX(CASE WHEN stat_name = 'BUSY_TIME' THEN value END) busy_time,
        MAX(CASE WHEN stat_name = 'IDLE_TIME' THEN value END) idle_time,
        MAX(CASE WHEN stat_name = 'IOWAIT_TIME' THEN value END) iowait_time
    FROM
        gv$osstat
    WHERE
        stat_name IN ('BUSY_TIME', 'IDLE_TIME', 'IOWAIT_TIME')
    GROUP BY
        inst_id
)
SELECT
    m.inst_id,
    ROUND(m.read_iops, 2) read_iops,
    ROUND(m.write_iops, 2) write_iops,
    ROUND(NVL(m.read_iops, 0) + NVL(m.write_iops, 0), 2) total_iops,
    ROUND(m.read_bps / 1024 / 1024, 2) read_mb_s,
    ROUND(m.write_bps / 1024 / 1024, 2) write_mb_s,
    ROUND((NVL(m.read_bps, 0) + NVL(m.write_bps, 0)) / 1024 / 1024, 2) total_mb_s,
    ROUND(m.host_cpu_pct, 2) host_cpu_pct,
    ROUND(m.db_cpu_pct, 2) db_cpu_pct,
    ROUND(m.db_wait_pct, 2) db_wait_pct,
    ROUND(o.iowait_time * 100 / NULLIF(o.busy_time + o.idle_time, 0), 2) iowait_pct_since_start
FROM
    m
    LEFT JOIN o
      ON o.inst_id = m.inst_id
ORDER BY
    m.inst_id;

PROMPT
PROMPT ===== 2) Historical IOWAIT% by instance (DBA_HIST_OSSTAT deltas) =====
WITH h AS (
    SELECT
        sn.dbid,
        sn.instance_number inst_id,
        sn.snap_id,
        sn.begin_interval_time,
        sn.end_interval_time,
        MAX(CASE WHEN os.stat_name = 'BUSY_TIME' THEN os.value END) busy_time,
        MAX(CASE WHEN os.stat_name = 'IDLE_TIME' THEN os.value END) idle_time,
        MAX(CASE WHEN os.stat_name = 'IOWAIT_TIME' THEN os.value END) iowait_time
    FROM
        dba_hist_snapshot sn
        JOIN dba_hist_osstat os
          ON os.dbid = sn.dbid
         AND os.instance_number = sn.instance_number
         AND os.snap_id = sn.snap_id
    WHERE
        sn.begin_interval_time > SYSDATE - (TO_NUMBER('&&hours_back') / 24)
        AND os.stat_name IN ('BUSY_TIME', 'IDLE_TIME', 'IOWAIT_TIME')
    GROUP BY
        sn.dbid,
        sn.instance_number,
        sn.snap_id,
        sn.begin_interval_time,
        sn.end_interval_time
),
d AS (
    SELECT
        dbid,
        inst_id,
        snap_id,
        begin_interval_time,
        end_interval_time,
        iowait_time - LAG(iowait_time) OVER (PARTITION BY dbid, inst_id ORDER BY snap_id) d_iowait,
        busy_time - LAG(busy_time) OVER (PARTITION BY dbid, inst_id ORDER BY snap_id) d_busy,
        idle_time - LAG(idle_time) OVER (PARTITION BY dbid, inst_id ORDER BY snap_id) d_idle
    FROM
        h
)
SELECT
    inst_id,
    TO_CHAR(begin_interval_time, 'YYYY-MM-DD HH24:MI:SS') begin_time,
    TO_CHAR(end_interval_time, 'YYYY-MM-DD HH24:MI:SS') end_time,
    ROUND(d_iowait * 100 / NULLIF(d_busy + d_idle, 0), 2) iowait_pct_interval
FROM
    d
WHERE
    d_iowait IS NOT NULL
ORDER BY
    begin_interval_time DESC,
    inst_id;

PROMPT
PROMPT ===== 3) Historical IOPS/MBPS by instance (DBA_HIST_SYSMETRIC_SUMMARY) =====
SELECT
    s.instance_number inst_id,
    TO_CHAR(s.begin_time, 'YYYY-MM-DD HH24:MI:SS') begin_time,
    TO_CHAR(s.end_time, 'YYYY-MM-DD HH24:MI:SS') end_time,
    ROUND(MAX(CASE WHEN s.metric_name = 'Physical Read Total IO Requests Per Sec' THEN s.average END), 2) read_iops,
    ROUND(MAX(CASE WHEN s.metric_name = 'Physical Write Total IO Requests Per Sec' THEN s.average END), 2) write_iops,
    ROUND(
        NVL(MAX(CASE WHEN s.metric_name = 'Physical Read Total IO Requests Per Sec' THEN s.average END), 0) +
        NVL(MAX(CASE WHEN s.metric_name = 'Physical Write Total IO Requests Per Sec' THEN s.average END), 0),
        2
    ) total_iops,
    ROUND(MAX(CASE WHEN s.metric_name = 'Physical Read Total Bytes Per Sec' THEN s.average END) / 1024 / 1024, 2) read_mb_s,
    ROUND(MAX(CASE WHEN s.metric_name = 'Physical Write Total Bytes Per Sec' THEN s.average END) / 1024 / 1024, 2) write_mb_s,
    ROUND(
        (
            NVL(MAX(CASE WHEN s.metric_name = 'Physical Read Total Bytes Per Sec' THEN s.average END), 0) +
            NVL(MAX(CASE WHEN s.metric_name = 'Physical Write Total Bytes Per Sec' THEN s.average END), 0)
        ) / 1024 / 1024,
        2
    ) total_mb_s
FROM
    dba_hist_sysmetric_summary s
WHERE
    s.begin_time > SYSDATE - (TO_NUMBER('&&hours_back') / 24)
    AND s.metric_name IN (
        'Physical Read Total IO Requests Per Sec',
        'Physical Write Total IO Requests Per Sec',
        'Physical Read Total Bytes Per Sec',
        'Physical Write Total Bytes Per Sec'
    )
GROUP BY
    s.instance_number,
    s.begin_time,
    s.end_time
ORDER BY
    s.begin_time DESC,
    s.instance_number;

PROMPT
PROMPT ===== 4) Filetype service time (ms) and request volume (GV$IOSTAT_FILE) =====
SELECT
    inst_id,
    filetype_name,
    (small_read_reqs + large_read_reqs) reads,
    (small_write_reqs + large_write_reqs) writes,
    ROUND(
        (
            NVL(small_read_servicetime, 0) * NVL(small_read_reqs, 0) +
            NVL(large_read_servicetime, 0) * NVL(large_read_reqs, 0)
        ) / NULLIF(small_read_reqs + large_read_reqs, 0),
        2
    ) avg_read_ms,
    ROUND(
        (
            NVL(small_write_servicetime, 0) * NVL(small_write_reqs, 0) +
            NVL(large_write_servicetime, 0) * NVL(large_write_reqs, 0)
        ) / NULLIF(small_write_reqs + large_write_reqs, 0),
        2
    ) avg_write_ms
FROM
    gv$iostat_file
ORDER BY
    avg_read_ms DESC NULLS LAST,
    avg_write_ms DESC NULLS LAST,
    inst_id,
    filetype_name;

PROMPT
PROMPT ===== 5) Top datafiles by read/write latency (GV$FILESTAT + GV$DATAFILE) =====
SELECT *
FROM (
    SELECT
        f.inst_id,
        d.name file_name,
        f.phyrds reads,
        f.phywrts writes,
        ROUND(f.readtim / NULLIF(f.phyrds, 0), 2) avg_read_ms,
        ROUND(f.writetim / NULLIF(f.phywrts, 0), 2) avg_write_ms
    FROM
        gv$filestat f
        JOIN gv$datafile d
          ON d.inst_id = f.inst_id
         AND d.file# = f.file#
    ORDER BY
        avg_read_ms DESC NULLS LAST,
        avg_write_ms DESC NULLS LAST
)
WHERE
    ROWNUM <= 30;

UNDEFINE hours_back
