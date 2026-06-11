SET PAGESIZE 200
SET LINESIZE 300
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN sid_serial FORMAT A18 HEADING 'SID,SERIAL'
COLUMN username FORMAT A20
COLUMN status FORMAT A10
COLUMN sql_id FORMAT A13
COLUMN start_time FORMAT A22
COLUMN elapsed_sec FORMAT 999,999,999
COLUMN used_ublk FORMAT 999,999,999
COLUMN used_urec FORMAT 999,999,999
COLUMN module FORMAT A22
COLUMN sql_text FORMAT A80

SELECT *
FROM (
    SELECT
        s.inst_id,
        s.sid || ',' || s.serial# sid_serial,
        s.username,
        s.status,
        s.sql_id,
        t.start_time,
        s.last_call_et elapsed_sec,
        t.used_ublk,
        t.used_urec,
        s.module,
        SUBSTR(q.sql_text, 1, 80) sql_text
    FROM
        gv$transaction t
        JOIN gv$session s
          ON s.inst_id = t.inst_id
         AND s.taddr = t.addr
        LEFT JOIN gv$sql q
          ON q.inst_id = s.inst_id
         AND q.sql_id = s.sql_id
         AND q.child_number = s.sql_child_number
    ORDER BY
        s.last_call_et DESC,
        t.used_ublk DESC
)
WHERE
    ROWNUM <= 100;
