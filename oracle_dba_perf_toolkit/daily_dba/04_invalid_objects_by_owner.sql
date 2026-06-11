SET PAGESIZE 200
SET LINESIZE 220
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN owner FORMAT A30
COLUMN object_type FORMAT A25
COLUMN invalid_count FORMAT 999,999,999

SELECT
    owner,
    object_type,
    COUNT(*) invalid_count
FROM
    dba_objects
WHERE
    status = 'INVALID'
GROUP BY
    owner,
    object_type
ORDER BY
    invalid_count DESC,
    owner,
    object_type;
