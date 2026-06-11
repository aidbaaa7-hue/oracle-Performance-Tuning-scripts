SET PAGESIZE 200
SET LINESIZE 320
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN sql_id FORMAT A13
COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN parsing_schema_name FORMAT A20
COLUMN parse_calls FORMAT 999,999,999,999
COLUMN executions FORMAT 999,999,999,999
COLUMN version_count FORMAT 999,999,999
COLUMN sharable_mem_mb FORMAT 999,999,999.99
COLUMN parse_exec_ratio FORMAT 999.99
COLUMN sql_text FORMAT A100

SELECT *
FROM (
    SELECT
        inst_id,
        sql_id,
        parsing_schema_name,
        parse_calls,
        executions,
        version_count,
        ROUND(sharable_mem / 1024 / 1024, 2) sharable_mem_mb,
        ROUND(parse_calls / NULLIF(executions, 0), 2) parse_exec_ratio,
        SUBSTR(sql_text, 1, 100) sql_text
    FROM
        gv$sqlarea
    WHERE
        executions > 0
    ORDER BY
        parse_exec_ratio DESC,
        version_count DESC,
        sharable_mem DESC
)
WHERE
    ROWNUM <= 100;
