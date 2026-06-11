SET PAGESIZE 200
SET LINESIZE 300
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 22_snapshot_too_old_sql_candidates_from_ash_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT days_back NUMBER DEFAULT 7 PROMPT 'Enter days to analyze [7]: '
DEFINE p_days_back = '&&days_back'
UNDEFINE days_back

COLUMN instance_number FORMAT 9999 HEADING 'INST'
COLUMN sql_id FORMAT A13 HEADING 'SQL_ID'
COLUMN ash_samples FORMAT 999,999,999 HEADING 'ASH_SAMPLES'
COLUMN on_cpu_samples FORMAT 999,999,999 HEADING 'CPU_SAMPLES'
COLUMN user_io_samples FORMAT 999,999,999 HEADING 'USERIO_SAMPLES'
COLUMN concurrency_samples FORMAT 999,999,999 HEADING 'CONC_SAMPLES'

WITH err_windows AS (
    SELECT
        instance_number,
        begin_time,
        end_time
    FROM
        dba_hist_undostat
    WHERE
        begin_time > SYSDATE - TO_NUMBER('&&p_days_back')
        AND ssolderrcnt > 0
),
ash_in_windows AS (
    SELECT
        a.instance_number,
        a.sql_id,
        COUNT(*) ash_samples,
        SUM(CASE WHEN a.session_state = 'ON CPU' THEN 1 ELSE 0 END) on_cpu_samples,
        SUM(CASE WHEN a.wait_class = 'User I/O' THEN 1 ELSE 0 END) user_io_samples,
        SUM(CASE WHEN a.wait_class = 'Concurrency' THEN 1 ELSE 0 END) concurrency_samples
    FROM
        dba_hist_active_sess_history a
        JOIN err_windows w
          ON w.instance_number = a.instance_number
         AND a.sample_time BETWEEN w.begin_time AND w.end_time
    WHERE
        a.sql_id IS NOT NULL
    GROUP BY
        a.instance_number,
        a.sql_id
)
SELECT *
FROM (
    SELECT
        instance_number,
        sql_id,
        ash_samples,
        on_cpu_samples,
        user_io_samples,
        concurrency_samples
    FROM
        ash_in_windows
    ORDER BY
        ash_samples DESC
)
WHERE
    ROWNUM <= 100;

UNDEFINE p_days_back
