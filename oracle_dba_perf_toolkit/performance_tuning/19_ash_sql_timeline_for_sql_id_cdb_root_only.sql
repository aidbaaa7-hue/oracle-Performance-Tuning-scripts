SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 19_ash_sql_timeline_for_sql_id_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT sql_id CHAR PROMPT 'Enter SQL_ID: '
ACCEPT hours_back NUMBER DEFAULT 24 PROMPT 'Enter hours to analyze from AWR ASH [24]: '
DEFINE p_sql_id = '&&sql_id'
DEFINE p_hours_back = '&&hours_back'
UNDEFINE sql_id
UNDEFINE hours_back

COLUMN sample_hour FORMAT A13
COLUMN instance_number FORMAT 9999 HEADING 'INST'
COLUMN wait_class FORMAT A18
COLUMN event FORMAT A40
COLUMN samples FORMAT 999,999,999
COLUMN on_cpu_samples FORMAT 999,999,999
COLUMN temp_mb FORMAT 999,999,999.99

SELECT
    TO_CHAR(TRUNC(sample_time, 'HH24'), 'YYYY-MM-DD HH24') sample_hour,
    instance_number,
    wait_class,
    event,
    COUNT(*) samples,
    SUM(CASE WHEN session_state = 'ON CPU' THEN 1 ELSE 0 END) on_cpu_samples,
    ROUND(SUM(temp_space_allocated) / 1024 / 1024, 2) temp_mb
FROM
    dba_hist_active_sess_history
WHERE
    sql_id = '&&p_sql_id'
    AND sample_time > SYSDATE - (TO_NUMBER('&&p_hours_back') / 24)
GROUP BY
    TRUNC(sample_time, 'HH24'),
    instance_number,
    wait_class,
    event
ORDER BY
    TRUNC(sample_time, 'HH24') DESC,
    instance_number,
    samples DESC;

UNDEFINE p_sql_id
UNDEFINE p_hours_back
