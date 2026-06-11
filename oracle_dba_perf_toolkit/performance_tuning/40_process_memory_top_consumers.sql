SET PAGESIZE 200
SET LINESIZE 320
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN pid FORMAT 999999 HEADING 'PID'
COLUMN spid FORMAT A10
COLUMN category FORMAT A22
COLUMN allocated_mb FORMAT 999,999,999.99
COLUMN used_mb FORMAT 999,999,999.99

SELECT *
FROM (
    SELECT
        pm.inst_id,
        p.pid,
        p.spid,
        pm.category,
        ROUND(pm.allocated / 1024 / 1024, 2) allocated_mb,
        ROUND(pm.used / 1024 / 1024, 2) used_mb
    FROM
        gv$process_memory pm
        JOIN gv$process p
          ON p.inst_id = pm.inst_id
         AND p.pid = pm.pid
    ORDER BY
        pm.allocated DESC
)
WHERE
    ROWNUM <= 200;
