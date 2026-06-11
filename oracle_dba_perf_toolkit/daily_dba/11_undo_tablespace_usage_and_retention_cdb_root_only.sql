SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 11_undo_tablespace_usage_and_retention_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN tablespace_name FORMAT A20
COLUMN total_mb FORMAT 999,999,999.99
COLUMN active_mb FORMAT 999,999,999.99
COLUMN unexpired_mb FORMAT 999,999,999.99
COLUMN expired_mb FORMAT 999,999,999.99
COLUMN used_mb FORMAT 999,999,999.99
COLUMN used_pct FORMAT 999.99
COLUMN reclaimable_mb FORMAT 999,999,999.99
COLUMN undo_retention_sec FORMAT 999,999,999

WITH undo_cfg AS (
    SELECT
        inst_id,
        MAX(CASE WHEN name = 'undo_tablespace' THEN TRIM(value) END) tablespace_name,
        MAX(CASE WHEN name = 'undo_retention' THEN TO_NUMBER(value) END) undo_retention_sec
    FROM
        gv$parameter
    WHERE
        name IN ('undo_tablespace', 'undo_retention')
        AND con_id IN (0, 1)
    GROUP BY
        inst_id
),
undo_files AS (
    SELECT
        tablespace_name,
        SUM(bytes) / 1024 / 1024 total_mb
    FROM
        cdb_data_files
    GROUP BY
        tablespace_name
),
undo_ext AS (
    SELECT
        tablespace_name,
        SUM(CASE WHEN status = 'ACTIVE' THEN bytes ELSE 0 END) / 1024 / 1024 active_mb,
        SUM(CASE WHEN status = 'UNEXPIRED' THEN bytes ELSE 0 END) / 1024 / 1024 unexpired_mb,
        SUM(CASE WHEN status = 'EXPIRED' THEN bytes ELSE 0 END) / 1024 / 1024 expired_mb
    FROM
        dba_undo_extents
    GROUP BY
        tablespace_name
)
SELECT
    c.inst_id,
    NVL(c.tablespace_name, '(NOT SET)') tablespace_name,
    ROUND(f.total_mb, 2) total_mb,
    ROUND(NVL(e.active_mb, 0), 2) active_mb,
    ROUND(NVL(e.unexpired_mb, 0), 2) unexpired_mb,
    ROUND(NVL(e.expired_mb, 0), 2) expired_mb,
    ROUND(NVL(e.active_mb, 0) + NVL(e.unexpired_mb, 0), 2) used_mb,
    ROUND((NVL(e.active_mb, 0) + NVL(e.unexpired_mb, 0)) * 100 / NULLIF(f.total_mb, 0), 2) used_pct,
    ROUND(NVL(e.expired_mb, 0), 2) reclaimable_mb,
    c.undo_retention_sec
FROM
    undo_cfg c
    LEFT JOIN undo_files f
      ON UPPER(f.tablespace_name) = UPPER(c.tablespace_name)
    LEFT JOIN undo_ext e
      ON UPPER(e.tablespace_name) = UPPER(c.tablespace_name)
ORDER BY
    c.inst_id;
