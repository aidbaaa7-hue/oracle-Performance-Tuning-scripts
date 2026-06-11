SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN owner FORMAT A20
COLUMN object_name FORMAT A35
COLUMN object_type FORMAT A12
COLUMN logical_reads FORMAT 999,999,999,999
COLUMN physical_reads FORMAT 999,999,999,999
COLUMN physical_writes FORMAT 999,999,999,999

SELECT
    owner,
    object_name,
    object_type,
    SUM(CASE WHEN statistic_name = 'logical reads' THEN value ELSE 0 END) logical_reads,
    SUM(CASE WHEN statistic_name = 'physical reads' THEN value ELSE 0 END) physical_reads,
    SUM(CASE WHEN statistic_name = 'physical writes' THEN value ELSE 0 END) physical_writes
FROM
    gv$segment_statistics
WHERE
    owner NOT IN ('SYS', 'SYSTEM')
GROUP BY
    owner,
    object_name,
    object_type
ORDER BY
    physical_reads DESC,
    logical_reads DESC;
