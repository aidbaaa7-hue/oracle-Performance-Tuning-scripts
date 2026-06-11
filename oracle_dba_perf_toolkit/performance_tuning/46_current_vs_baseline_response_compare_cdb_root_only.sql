SET PAGESIZE 200
SET LINESIZE 320
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 46_current_vs_baseline_response_compare_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT baseline_days NUMBER DEFAULT 7 PROMPT 'Enter baseline days (excluding last 1 hour) [7]: '
DEFINE p_baseline_days = '&&baseline_days'
UNDEFINE baseline_days

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN metric_name FORMAT A30 HEADING 'METRIC'
COLUMN current_value FORMAT 999,999,999.99 HEADING 'CURRENT'
COLUMN baseline_value FORMAT 999,999,999.99 HEADING 'BASELINE'
COLUMN delta_pct FORMAT 999,999.99 HEADING 'DELTA%'

WITH curr AS (
    SELECT
        inst_id,
        metric_name,
        value cur_val
    FROM
        gv$sysmetric
    WHERE
        group_id = 2
        AND metric_name IN ('Database Time Per Sec', 'SQL Service Response Time', 'Executions Per Sec')
),
base AS (
    SELECT
        instance_number inst_id,
        metric_name,
        AVG(average) base_val
    FROM
        dba_hist_sysmetric_summary
    WHERE
        begin_time BETWEEN SYSDATE - TO_NUMBER('&&p_baseline_days') AND SYSDATE - (1/24)
        AND metric_name IN ('Database Time Per Sec', 'SQL Service Response Time', 'Executions Per Sec')
    GROUP BY
        instance_number,
        metric_name
)
SELECT
    c.inst_id,
    c.metric_name,
    ROUND(c.cur_val, 2) current_value,
    ROUND(b.base_val, 2) baseline_value,
    ROUND((c.cur_val - b.base_val) * 100 / NULLIF(b.base_val, 0), 2) delta_pct
FROM
    curr c
    LEFT JOIN base b
      ON b.inst_id = c.inst_id
     AND b.metric_name = c.metric_name
ORDER BY
    c.inst_id,
    c.metric_name;

UNDEFINE p_baseline_days
