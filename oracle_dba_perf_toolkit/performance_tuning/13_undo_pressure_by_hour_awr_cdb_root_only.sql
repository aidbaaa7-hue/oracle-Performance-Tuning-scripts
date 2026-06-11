SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 13_undo_pressure_by_hour_awr_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT days_back NUMBER DEFAULT 3 PROMPT 'Enter days to analyze [3]: '

COLUMN begin_time FORMAT A20
COLUMN undoblks FORMAT 999,999,999,999
COLUMN txncount FORMAT 999,999,999
COLUMN maxquerylen_sec FORMAT 999,999,999
COLUMN ssolderrcnt FORMAT 999,999,999
COLUMN nospaceerrcnt FORMAT 999,999,999
COLUMN tuned_undoretention FORMAT 999,999,999

SELECT
    TO_CHAR(begin_time, 'YYYY-MM-DD HH24:MI:SS') begin_time,
    undoblks,
    txncount,
    maxquerylen maxquerylen_sec,
    ssolderrcnt,
    nospaceerrcnt,
    tuned_undoretention
FROM
    dba_hist_undostat
WHERE
    begin_time > SYSDATE - &days_back
ORDER BY
    begin_time DESC;
