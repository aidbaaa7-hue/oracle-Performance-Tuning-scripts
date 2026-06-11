SET PAGESIZE 200
SET LINESIZE 320
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN sql_id FORMAT A13 HEADING 'SQL_ID'
COLUMN plan_hash_value FORMAT 9999999999999 HEADING 'PLAN_HASH'
COLUMN schema_name FORMAT A20 HEADING 'SCHEMA'
COLUMN execs FORMAT 999,999,999,999 HEADING 'EXECS'
COLUMN avg_elapsed_ms FORMAT 999,999,999.99 HEADING 'AVG_ELAP_MS'
COLUMN avg_cpu_ms FORMAT 999,999,999.99 HEADING 'AVG_CPU_MS'
COLUMN rows_per_exec FORMAT 999,999,999.99 HEADING 'ROWS/EXEC'
COLUMN lio_per_exec FORMAT 999,999,999.99 HEADING 'LIO/EXEC'
COLUMN pio_per_exec FORMAT 999,999,999.99 HEADING 'PIO/EXEC'
COLUMN sql_text FORMAT A90 HEADING 'SQL_TEXT'

SELECT *
FROM (
    SELECT
        s.sql_id,
        s.plan_hash_value,
        NVL(u.username, TO_CHAR(s.parsing_schema_id)) schema_name,
        s.executions execs,
        ROUND((s.elapsed_time / NULLIF(s.executions, 0)) / 1000, 2) avg_elapsed_ms,
        ROUND((s.cpu_time / NULLIF(s.executions, 0)) / 1000, 2) avg_cpu_ms,
        ROUND(s.rows_processed / NULLIF(s.executions, 0), 2) rows_per_exec,
        ROUND(s.buffer_gets / NULLIF(s.executions, 0), 2) lio_per_exec,
        ROUND(s.disk_reads / NULLIF(s.executions, 0), 2) pio_per_exec,
        REGEXP_REPLACE(SUBSTR(s.sql_text, 1, 90), '[[:space:]]+', ' ') sql_text
    FROM
        v$sqlstats s
        LEFT JOIN all_users u
          ON u.user_id = s.parsing_schema_id
    WHERE
        s.executions > 0
    ORDER BY
        avg_elapsed_ms DESC,
        s.executions DESC
)
WHERE ROWNUM <= 50;
