SET PAGESIZE 200
SET LINESIZE 240
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN sid FORMAT A20
COLUMN username FORMAT A20
COLUMN sql_id FORMAT A13
COLUMN operation_type FORMAT A20
COLUMN policy FORMAT A10
COLUMN actual_mem_mb FORMAT 999,999,999.99
COLUMN tempseg_mb FORMAT 999,999,999.99
COLUMN number_passes FORMAT 999,999,999

SELECT
    s.inst_id || ':' || s.sid || ',' || s.serial# sid,
    s.username,
    w.sql_id,
    w.operation_type,
    w.policy,
    ROUND(w.actual_mem_used / 1024 / 1024, 2) actual_mem_mb,
    ROUND(w.tempseg_size / 1024 / 1024, 2) tempseg_mb,
    w.number_passes
FROM
    gv$sql_workarea_active w
    JOIN gv$session s
      ON s.inst_id = w.inst_id
     AND s.sid = w.sid
WHERE
    w.number_passes > 0
ORDER BY
    w.number_passes DESC,
    tempseg_mb DESC;
