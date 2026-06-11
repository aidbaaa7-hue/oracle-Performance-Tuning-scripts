SET PAGESIZE 200
SET LINESIZE 240
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN low_optimal_size FORMAT A20
COLUMN high_optimal_size FORMAT A20
COLUMN optimal_executions FORMAT 999,999,999,999
COLUMN onepass_executions FORMAT 999,999,999,999
COLUMN multipasses_executions FORMAT 999,999,999,999
COLUMN spill_pct FORMAT 999.99

SELECT
    low_optimal_size,
    high_optimal_size,
    SUM(optimal_executions) optimal_executions,
    SUM(onepass_executions) onepass_executions,
    SUM(multipasses_executions) multipasses_executions,
    ROUND((SUM(onepass_executions) + SUM(multipasses_executions)) * 100 /
          NULLIF(SUM(optimal_executions) + SUM(onepass_executions) + SUM(multipasses_executions), 0), 2) spill_pct
FROM
    gv$sql_workarea_histogram
GROUP BY
    low_optimal_size,
    high_optimal_size
ORDER BY
    low_optimal_size;
