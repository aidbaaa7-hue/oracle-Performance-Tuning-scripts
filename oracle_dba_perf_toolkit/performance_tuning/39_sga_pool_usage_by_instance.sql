SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN pool FORMAT A20
COLUMN name FORMAT A35
COLUMN mb FORMAT 999,999,999,999.99

SELECT
    inst_id,
    NVL(pool, 'NOPOOL') pool,
    name,
    ROUND(SUM(bytes) / 1024 / 1024, 2) mb
FROM
    gv$sgastat
WHERE
    pool IN ('shared pool', 'large pool', 'java pool', 'streams pool')
       OR pool IS NULL
GROUP BY
    inst_id,
    NVL(pool, 'NOPOOL'),
    name
ORDER BY
    inst_id,
    pool,
    mb DESC;
