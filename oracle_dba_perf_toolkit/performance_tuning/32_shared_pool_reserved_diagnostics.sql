SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN request_failures FORMAT 999,999,999
COLUMN last_failure_size FORMAT 999,999,999,999
COLUMN free_space FORMAT 999,999,999,999
COLUMN avg_free_size FORMAT 999,999,999,999
COLUMN used_space FORMAT 999,999,999,999

SELECT
    inst_id,
    request_failures,
    last_failure_size,
    free_space,
    avg_free_size,
    used_space
FROM
    gv$shared_pool_reserved
ORDER BY
    request_failures DESC,
    inst_id;
