SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN sid_serial FORMAT A15 HEADING 'SID,SERIAL'
COLUMN username FORMAT A20
COLUMN sql_id FORMAT A13
COLUMN exec_start FORMAT A19
COLUMN elapsed_sec FORMAT 999,999,999
COLUMN undo_retention_sec FORMAT 999,999,999
COLUMN risk FORMAT A8
COLUMN event FORMAT A35

WITH ur AS (
    SELECT TO_NUMBER(value) undo_retention_sec
    FROM v$parameter
    WHERE name = 'undo_retention'
)
SELECT
    s.sid || ',' || s.serial# sid_serial,
    s.username,
    s.sql_id,
    TO_CHAR(s.sql_exec_start, 'YYYY-MM-DD HH24:MI:SS') exec_start,
    s.last_call_et elapsed_sec,
    ur.undo_retention_sec,
    CASE
        WHEN s.last_call_et > ur.undo_retention_sec THEN 'HIGH'
        WHEN s.last_call_et > ur.undo_retention_sec * 0.8 THEN 'MEDIUM'
        ELSE 'LOW'
    END risk,
    s.event
FROM
    v$session s
    CROSS JOIN ur
WHERE
    s.type = 'USER'
    AND s.status = 'ACTIVE'
    AND s.sql_id IS NOT NULL
ORDER BY
    s.last_call_et DESC;
