SET PAGESIZE 200
SET LINESIZE 260
SET LONG 100000
SET LONGCHUNKSIZE 100000
SET TRIMSPOOL ON
SET TRIMOUT ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF
SET WRAP OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN instance_name FORMAT A10 HEADING 'INST_NAME'
COLUMN session_id FORMAT A14 HEADING 'INST:SID,SER'
COLUMN username FORMAT A14 HEADING 'USERNAME'
COLUMN status FORMAT A10
COLUMN sql_id FORMAT A13 HEADING 'SQL_ID'
COLUMN sql_exec_start FORMAT A16 HEADING 'EXEC_START'
COLUMN event FORMAT A28 HEADING 'EVENT'
COLUMN wait_class FORMAT A12 HEADING 'WAIT_CLASS'
COLUMN wait_sec FORMAT 999,999 HEADING 'WAIT_S'
COLUMN temp_mb FORMAT 999,999,990.9 HEADING 'TEMP_MB'
COLUMN undo_blocks FORMAT 999,999,999 HEADING 'UNDO_BLK'
COLUMN module FORMAT A18 HEADING 'MODULE'
COLUMN sql_text FORMAT A55 HEADING 'SQL_TEXT'

SELECT *
FROM (
    SELECT
        s.inst_id,
        i.instance_name,
        s.inst_id || ':' || s.sid || ',' || s.serial# session_id,
        s.username,
        s.status,
        s.sql_id,
        TO_CHAR(s.sql_exec_start, 'MM-DD HH24:MI:SS') sql_exec_start,
        s.event,
        s.wait_class,
        s.seconds_in_wait wait_sec,
        ROUND(NVL(tu.temp_mb, 0), 2) temp_mb,
        NVL(tr.used_ublk, 0) undo_blocks,
        s.module,
        REGEXP_REPLACE(SUBSTR(q.sql_text, 1, 55), '[[:space:]]+', ' ') sql_text
    FROM
        gv$session s
        JOIN gv$instance i
          ON i.inst_id = s.inst_id
        LEFT JOIN (
            SELECT
                t.inst_id,
                t.session_addr,
                SUM(t.blocks * ts.block_size) / 1024 / 1024 temp_mb
            FROM
                gv$tempseg_usage t
                JOIN dba_tablespaces ts
                  ON ts.tablespace_name = t.tablespace
            GROUP BY
                t.inst_id,
                t.session_addr
        ) tu
          ON tu.inst_id = s.inst_id
         AND tu.session_addr = s.saddr
        LEFT JOIN gv$transaction tr
          ON tr.inst_id = s.inst_id
         AND tr.ses_addr = s.saddr
        LEFT JOIN gv$sql q
          ON q.inst_id = s.inst_id
         AND q.sql_id = s.sql_id
         AND q.child_number = s.sql_child_number
    WHERE
        s.type = 'USER'
        AND s.sql_id IS NOT NULL
    ORDER BY
        NVL(tu.temp_mb, 0) DESC,
        NVL(tr.used_ublk, 0) DESC,
        s.last_call_et DESC
)
WHERE
    ROWNUM <= 100;
