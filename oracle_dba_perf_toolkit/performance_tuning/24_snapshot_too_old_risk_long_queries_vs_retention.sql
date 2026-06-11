SET PAGESIZE 200
SET LINESIZE 240
SET TRIMSPOOL ON
SET TRIMOUT ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF
SET WRAP ON

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN sid_serial FORMAT A12 HEADING 'SID,SER'
COLUMN username FORMAT A16 HEADING 'USERNAME'
COLUMN sql_id FORMAT A13 HEADING 'SQL_ID'
COLUMN exec_start FORMAT A14 HEADING 'EXEC_START'
COLUMN elapsed_sec FORMAT 999,999,999 HEADING 'ELAP_S'
COLUMN undo_retention_sec FORMAT 999,999,999 HEADING 'RET_S'
COLUMN risk FORMAT A6 HEADING 'RISK'
COLUMN event FORMAT A26 HEADING 'EVENT'
COLUMN sql_text FORMAT A60 WORD_WRAPPED HEADING 'SQL_TEXT'

WITH ur AS (
    SELECT
        inst_id,
        TO_NUMBER(value) undo_retention_sec
    FROM
        gv$parameter
    WHERE
        name = 'undo_retention'
        AND con_id IN (0, 1)
)
SELECT
    s.inst_id,
    s.sid || ',' || s.serial# sid_serial,
    s.username,
    s.sql_id,
    TO_CHAR(s.sql_exec_start, 'MM-DD HH24:MI:SS') exec_start,
    s.last_call_et elapsed_sec,
    ur.undo_retention_sec,
    CASE
        WHEN s.last_call_et > ur.undo_retention_sec THEN 'HIGH'
        WHEN s.last_call_et > ur.undo_retention_sec * 0.8 THEN 'MEDIUM'
        ELSE 'LOW'
    END risk,
    s.event,
    REGEXP_REPLACE(SUBSTR(q.sql_text, 1, 60), '[[:space:]]+', ' ') sql_text
FROM
    gv$session s
    JOIN ur
      ON ur.inst_id = s.inst_id
    LEFT JOIN gv$sql q
      ON q.inst_id = s.inst_id
     AND q.sql_id = s.sql_id
     AND q.child_number = s.sql_child_number
WHERE
    s.type = 'USER'
    AND s.sql_id IS NOT NULL
    AND s.status = 'ACTIVE'
ORDER BY
    s.last_call_et DESC;
