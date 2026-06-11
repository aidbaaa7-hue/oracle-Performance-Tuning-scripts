SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 21_snapshot_too_old_undo_timeline_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT days_back NUMBER DEFAULT 7 PROMPT 'Enter days to analyze [7]: '
DEFINE p_days_back = '&&days_back'
UNDEFINE days_back

COLUMN begin_time FORMAT A19 HEADING 'BEGIN_TIME'
COLUMN end_time FORMAT A19 HEADING 'END_TIME'
COLUMN instance_number FORMAT 9999 HEADING 'INST'
COLUMN ssolderrcnt FORMAT 999,999,999 HEADING 'ORA1555_CNT'
COLUMN nospaceerrcnt FORMAT 999,999,999 HEADING 'NOSPACE_CNT'
COLUMN tuned_undoretention FORMAT 999,999,999 HEADING 'TUNED_RET'
COLUMN maxquerylen FORMAT 999,999,999 HEADING 'MAX_QRY_SEC'
COLUMN txncount FORMAT 999,999,999 HEADING 'TXN_CNT'

SELECT
    TO_CHAR(begin_time, 'YYYY-MM-DD HH24:MI:SS') begin_time,
    TO_CHAR(end_time, 'YYYY-MM-DD HH24:MI:SS') end_time,
    instance_number,
    ssolderrcnt,
    nospaceerrcnt,
    tuned_undoretention,
    maxquerylen,
    txncount
FROM
    dba_hist_undostat
WHERE
    begin_time > SYSDATE - TO_NUMBER('&&p_days_back')
ORDER BY
    begin_time DESC,
    instance_number;

UNDEFINE p_days_back
