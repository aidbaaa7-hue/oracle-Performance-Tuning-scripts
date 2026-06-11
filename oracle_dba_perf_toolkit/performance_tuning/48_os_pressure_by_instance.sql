SET PAGESIZE 200
SET LINESIZE 300
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN host_name FORMAT A30 HEADING 'HOST'
COLUMN load FORMAT 999,999,999.99 HEADING 'LOAD'
COLUMN num_cpu FORMAT 999,999 HEADING 'CPU_CNT'
COLUMN cpu_busy_pct FORMAT 999.99 HEADING 'CPU_BUSY%'
COLUMN mem_free_mb FORMAT 999,999,999.99 HEADING 'MEM_FREE_MB'
COLUMN phys_read_mb_s FORMAT 999,999,999.99 HEADING 'PHYR_MB/S'
COLUMN phys_write_mb_s FORMAT 999,999,999.99 HEADING 'PHYW_MB/S'

WITH os AS (
    SELECT
        inst_id,
        MAX(CASE WHEN stat_name = 'LOAD' THEN value END) load,
        MAX(CASE WHEN stat_name = 'NUM_CPU_CORES' THEN value END) num_cpu,
        MAX(CASE WHEN stat_name = 'BUSY_TIME' THEN value END) busy_time,
        MAX(CASE WHEN stat_name = 'IDLE_TIME' THEN value END) idle_time,
        MAX(CASE WHEN stat_name = 'FREE_MEMORY_BYTES' THEN value END) free_mem
    FROM
        gv$osstat
    GROUP BY
        inst_id
),
sm AS (
    SELECT
        inst_id,
        MAX(CASE WHEN metric_name = 'Physical Read Total Bytes Per Sec' THEN value END) phyr_b_s,
        MAX(CASE WHEN metric_name = 'Physical Write Total Bytes Per Sec' THEN value END) phyw_b_s
    FROM
        gv$sysmetric
    WHERE
        group_id = 2
    GROUP BY
        inst_id
)
SELECT
    i.inst_id,
    i.host_name,
    ROUND(o.load, 2) load,
    o.num_cpu,
    ROUND(o.busy_time * 100 / NULLIF(o.busy_time + o.idle_time, 0), 2) cpu_busy_pct,
    ROUND(o.free_mem / 1024 / 1024, 2) mem_free_mb,
    ROUND(sm.phyr_b_s / 1024 / 1024, 2) phys_read_mb_s,
    ROUND(sm.phyw_b_s / 1024 / 1024, 2) phys_write_mb_s
FROM
    gv$instance i
    LEFT JOIN os o ON o.inst_id = i.inst_id
    LEFT JOIN sm ON sm.inst_id = i.inst_id
ORDER BY
    i.inst_id;
