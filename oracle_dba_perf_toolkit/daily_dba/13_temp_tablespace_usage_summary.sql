SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN scope FORMAT A6 HEADING 'SCOPE'
COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN tablespace_name FORMAT A25
COLUMN total_mb FORMAT 999,999,999.99
COLUMN used_mb FORMAT 999,999,999.99
COLUMN free_mb FORMAT 999,999,999.99
COLUMN used_pct FORMAT 999.99

WITH total_space AS (
    SELECT
        tablespace_name,
        SUM(bytes) / 1024 / 1024 total_mb
    FROM
        dba_temp_files
    GROUP BY
        tablespace_name
),
inst_used AS (
    SELECT
        inst_id,
        t.tablespace tablespace_name,
        SUM(t.blocks * ts.block_size) / 1024 / 1024 used_mb
    FROM
        gv$tempseg_usage t
        JOIN dba_tablespaces ts
          ON ts.tablespace_name = t.tablespace
    GROUP BY
        inst_id,
        t.tablespace
),
inst_list AS (
    SELECT inst_id
    FROM gv$instance
),
inst_ts AS (
    SELECT
        i.inst_id,
        t.tablespace_name,
        t.total_mb
    FROM
        inst_list i
        CROSS JOIN total_space t
),
cluster_used AS (
    SELECT
        tablespace_name,
        SUM(used_mb) used_mb
    FROM
        inst_used
    GROUP BY
        tablespace_name
)
SELECT
    'INST' scope,
    it.inst_id,
    it.tablespace_name,
    ROUND(it.total_mb, 2) total_mb,
    ROUND(NVL(u.used_mb, 0), 2) used_mb,
    ROUND(it.total_mb - NVL(u.used_mb, 0), 2) free_mb,
    ROUND(NVL(u.used_mb, 0) * 100 / NULLIF(it.total_mb, 0), 2) used_pct
FROM
    inst_ts it
    LEFT JOIN inst_used u
      ON u.inst_id = it.inst_id
     AND u.tablespace_name = it.tablespace_name
UNION ALL
SELECT
    'CLSTR' scope,
    0 inst_id,
    t.tablespace_name,
    ROUND(t.total_mb, 2) total_mb,
    ROUND(NVL(c.used_mb, 0), 2) used_mb,
    ROUND(t.total_mb - NVL(c.used_mb, 0), 2) free_mb,
    ROUND(NVL(c.used_mb, 0) * 100 / NULLIF(t.total_mb, 0), 2) used_pct
FROM
    total_space t
    LEFT JOIN cluster_used c
      ON c.tablespace_name = t.tablespace_name
ORDER BY
    tablespace_name,
    scope DESC,
    inst_id;
