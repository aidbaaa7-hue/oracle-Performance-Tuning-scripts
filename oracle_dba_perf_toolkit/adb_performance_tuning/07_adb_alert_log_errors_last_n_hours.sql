SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

ACCEPT hours_back NUMBER DEFAULT 1 PROMPT 'Enter hours to search [1]: '
DEFINE p_hours_back = '&&hours_back'
UNDEFINE hours_back

COLUMN event_time FORMAT A19 HEADING 'EVENT_TIME'
COLUMN ora_code FORMAT A10 HEADING 'ORA_CODE'
COLUMN message_text FORMAT A180 WORD_WRAPPED HEADING 'ERROR_MESSAGE'

SELECT
    TO_CHAR(originating_timestamp, 'YYYY-MM-DD HH24:MI:SS') event_time,
    REGEXP_SUBSTR(message_text, 'ORA-[0-9]{5}') ora_code,
    SUBSTR(message_text, 1, 180) message_text
FROM
    v$diag_alert_ext
WHERE
    originating_timestamp > SYSTIMESTAMP - NUMTODSINTERVAL(TO_NUMBER('&&p_hours_back'), 'HOUR')
    AND REGEXP_LIKE(message_text, 'ORA-[0-9]{5}')
ORDER BY
    originating_timestamp DESC;

UNDEFINE p_hours_back
