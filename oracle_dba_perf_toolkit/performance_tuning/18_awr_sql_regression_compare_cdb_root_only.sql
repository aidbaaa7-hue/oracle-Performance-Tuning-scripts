SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 18_awr_sql_regression_compare_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT sql_id CHAR PROMPT 'Enter SQL_ID: '
ACCEPT days_back NUMBER DEFAULT 14 PROMPT 'Enter days window to analyze [14]: '
DEFINE p_sql_id = '&&sql_id'
DEFINE p_days_back = '&&days_back'
UNDEFINE sql_id
UNDEFINE days_back

COLUMN period FORMAT A12
COLUMN instance_number FORMAT 9999 HEADING 'INST'
COLUMN executions FORMAT 999,999,999,999
COLUMN elapsed_sec FORMAT 999,999,999,999.99
COLUMN cpu_sec FORMAT 999,999,999,999.99
COLUMN io_wait_sec FORMAT 999,999,999,999.99
COLUMN avg_elapsed_ms FORMAT 999,999,999.99
COLUMN avg_cpu_ms FORMAT 999,999,999.99
COLUMN avg_io_ms FORMAT 999,999,999.99

WITH d AS (
    SELECT
        sn.begin_interval_time,
        s.instance_number,
        s.executions_delta execs,
        s.elapsed_time_delta elapsed_us,
        s.cpu_time_delta cpu_us,
        s.iowait_delta io_us
    FROM
        dba_hist_sqlstat s
        JOIN dba_hist_snapshot sn
          ON sn.snap_id = s.snap_id
         AND sn.dbid = s.dbid
         AND sn.instance_number = s.instance_number
    WHERE
        s.sql_id = '&&p_sql_id'
        AND sn.begin_interval_time > SYSDATE - TO_NUMBER('&&p_days_back')
),
split_data AS (
    SELECT
        CASE
            WHEN begin_interval_time > SYSDATE - 1 THEN 'LAST_24H'
            ELSE 'BASELINE'
        END period,
        instance_number,
        execs,
        elapsed_us,
        cpu_us,
        io_us
    FROM d
)
SELECT
    period,
    instance_number,
    SUM(execs) executions,
    ROUND(SUM(elapsed_us) / 1000000, 2) elapsed_sec,
    ROUND(SUM(cpu_us) / 1000000, 2) cpu_sec,
    ROUND(SUM(io_us) / 1000000, 2) io_wait_sec,
    ROUND((SUM(elapsed_us) / NULLIF(SUM(execs), 0)) / 1000, 2) avg_elapsed_ms,
    ROUND((SUM(cpu_us) / NULLIF(SUM(execs), 0)) / 1000, 2) avg_cpu_ms,
    ROUND((SUM(io_us) / NULLIF(SUM(execs), 0)) / 1000, 2) avg_io_ms
FROM
    split_data
GROUP BY
    period,
    instance_number
ORDER BY
    period,
    instance_number;

UNDEFINE p_sql_id
UNDEFINE p_days_back
