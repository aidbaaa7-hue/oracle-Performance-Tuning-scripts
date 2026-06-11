SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN log_file_sync_ms FORMAT 999,999,999.99 HEADING 'LFSYNC_MS'
COLUMN commits_per_sec FORMAT 999,999,999.99 HEADING 'COMMITS/S'
COLUMN redo_mb_per_sec FORMAT 999,999,999.99 HEADING 'REDO_MB/S'
COLUMN note FORMAT A70

WITH e AS (
    SELECT
        inst_id,
        MAX(CASE WHEN event = 'log file sync' THEN time_waited_micro END) time_waited_micro,
        MAX(CASE WHEN event = 'log file sync' THEN total_waits END) total_waits
    FROM
        gv$system_event
    GROUP BY
        inst_id
),
m AS (
    SELECT
        inst_id,
        MAX(CASE WHEN metric_name = 'User Commits Per Sec' THEN value END) commits_per_sec,
        MAX(CASE WHEN metric_name = 'Redo Generated Per Sec' THEN value END) redo_b_per_sec
    FROM
        gv$sysmetric
    WHERE
        group_id = 2
    GROUP BY
        inst_id
)
SELECT
    i.inst_id,
    ROUND(e.time_waited_micro / NULLIF(e.total_waits, 0) / 1000, 2) log_file_sync_ms,
    ROUND(m.commits_per_sec, 2) commits_per_sec,
    ROUND(m.redo_b_per_sec / 1024 / 1024, 2) redo_mb_per_sec,
    CASE
        WHEN (e.time_waited_micro / NULLIF(e.total_waits, 0) / 1000) >= 20 THEN 'Investigate redo I/O and commit batching'
        WHEN (e.time_waited_micro / NULLIF(e.total_waits, 0) / 1000) >= 8 THEN 'Watch commit latency trend'
        ELSE 'Commit latency looks healthy'
    END note
FROM
    gv$instance i
    LEFT JOIN e ON e.inst_id = i.inst_id
    LEFT JOIN m ON m.inst_id = i.inst_id
ORDER BY
    i.inst_id;
