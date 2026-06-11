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
        RAISE_APPLICATION_ERROR(-20001, 'Run 37_pga_sga_memory_errors_from_alert_log_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT hours_back NUMBER DEFAULT 168 PROMPT 'Enter hours to analyze [168]: '
DEFINE p_hours_back = '&&hours_back'
UNDEFINE hours_back

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN event_time FORMAT A19 HEADING 'EVENT_TIME'
COLUMN con_id FORMAT 9999 HEADING 'CON'
COLUMN message_text FORMAT A180 HEADING 'MESSAGE'

SELECT
    TO_NUMBER(SYS_CONTEXT('USERENV', 'INSTANCE')) inst_id,
    TO_CHAR(originating_timestamp, 'YYYY-MM-DD HH24:MI:SS') event_time,
    con_id,
    SUBSTR(message_text, 1, 180) message_text
FROM
    v$diag_alert_ext
WHERE
    originating_timestamp > SYSTIMESTAMP - NUMTODSINTERVAL(TO_NUMBER('&&p_hours_back'), 'HOUR')
    AND (
        message_text LIKE '%ORA-04030%'
        OR message_text LIKE '%ORA-04031%'
        OR LOWER(message_text) LIKE '%out of memory%'
    )
ORDER BY
    originating_timestamp DESC;

UNDEFINE p_hours_back
