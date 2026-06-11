SET PAGESIZE 200
SET LINESIZE 320
SET LONG 20000
SET LONGCHUNKSIZE 20000
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 30_share_pool_errors_from_alert_log_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT hours_back NUMBER DEFAULT 72 PROMPT 'Enter hours to analyze [72]: '
DEFINE p_hours_back = '&&hours_back'
UNDEFINE hours_back

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN event_time FORMAT A19 HEADING 'EVENT_TIME'
COLUMN con_id FORMAT 9999 HEADING 'CON'
COLUMN sql_id FORMAT A13 HEADING 'SQL_ID'
COLUMN message_text FORMAT A160 HEADING 'MESSAGE'

SELECT
    TO_NUMBER(SYS_CONTEXT('USERENV', 'INSTANCE')) inst_id,
    TO_CHAR(originating_timestamp, 'YYYY-MM-DD HH24:MI:SS') event_time,
    con_id,
    REGEXP_SUBSTR(message_text, 'SQL ID: ([0-9a-z]+)', 1, 1, NULL, 1) sql_id,
    SUBSTR(message_text, 1, 160) message_text
FROM
    v$diag_alert_ext
WHERE
    originating_timestamp > SYSTIMESTAMP - NUMTODSINTERVAL(TO_NUMBER('&&p_hours_back'), 'HOUR')
    AND (
        message_text LIKE '%ORA-04031%'
        OR message_text LIKE '%shared pool%'
        OR message_text LIKE '%library cache%'
    )
ORDER BY
    originating_timestamp DESC;

UNDEFINE p_hours_back
