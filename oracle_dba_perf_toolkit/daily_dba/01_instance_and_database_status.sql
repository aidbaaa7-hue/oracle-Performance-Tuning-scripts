SET PAGESIZE 200
SET LINESIZE 240
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN instance_name FORMAT A14
COLUMN host_name FORMAT A30
COLUMN version FORMAT A16
COLUMN status FORMAT A10
COLUMN startup_time FORMAT A20
COLUMN thread# FORMAT 9999 HEADING 'THREAD'
COLUMN database_role FORMAT A16
COLUMN open_mode FORMAT A20
COLUMN log_mode FORMAT A12

SELECT
    i.inst_id,
    i.instance_name,
    i.host_name,
    i.version,
    i.status,
    TO_CHAR(i.startup_time, 'YYYY-MM-DD HH24:MI:SS') startup_time,
    i.thread#,
    d.database_role,
    d.open_mode,
    d.log_mode
FROM
    gv$instance i
    CROSS JOIN v$database d
ORDER BY
    i.inst_id;
