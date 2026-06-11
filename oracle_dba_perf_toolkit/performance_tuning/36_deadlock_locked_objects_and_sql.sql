SET PAGESIZE 200
SET LINESIZE 320
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN sid_serial FORMAT A18 HEADING 'SID,SERIAL'
COLUMN username FORMAT A20
COLUMN owner FORMAT A20
COLUMN object_name FORMAT A32
COLUMN object_type FORMAT A14
COLUMN locked_mode FORMAT 999
COLUMN sql_id FORMAT A13
COLUMN sql_text FORMAT A90

SELECT
    s.inst_id,
    s.sid || ',' || s.serial# sid_serial,
    s.username,
    o.owner,
    o.object_name,
    o.object_type,
    l.locked_mode,
    s.sql_id,
    SUBSTR(q.sql_text, 1, 90) sql_text
FROM
    gv$locked_object l
    JOIN dba_objects o ON o.object_id = l.object_id
    JOIN gv$session s
      ON s.inst_id = l.inst_id
     AND s.sid = l.session_id
    LEFT JOIN gv$sql q
      ON q.inst_id = s.inst_id
     AND q.sql_id = s.sql_id
     AND q.child_number = s.sql_child_number
ORDER BY
    l.locked_mode DESC,
    s.inst_id,
    s.sid;
