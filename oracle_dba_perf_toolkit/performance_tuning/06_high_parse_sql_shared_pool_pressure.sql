SET PAGESIZE 200
SET LINESIZE 270
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN sql_id FORMAT A13
COLUMN parsing_schema_name FORMAT A25
COLUMN parse_calls FORMAT 999,999,999,999
COLUMN executions FORMAT 999,999,999,999
COLUMN parse_to_exec_ratio FORMAT 999.999
COLUMN sql_text FORMAT A100

SELECT *
FROM (
    SELECT
        sql_id,
        parsing_schema_name,
        SUM(parse_calls) parse_calls,
        SUM(executions) executions,
        ROUND(SUM(parse_calls) / NULLIF(SUM(executions), 0), 3) parse_to_exec_ratio,
        MAX(SUBSTR(sql_text, 1, 100)) sql_text
    FROM
        gv$sqlarea
    WHERE
        executions > 0
    GROUP BY
        sql_id,
        parsing_schema_name
    ORDER BY
        parse_to_exec_ratio DESC,
        parse_calls DESC
)
WHERE
    ROWNUM <= 50;
