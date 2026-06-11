SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN name FORMAT A45
COLUMN value_mb FORMAT 999,999,999,999.99

SELECT
    inst_id,
    name,
    ROUND(value / 1024 / 1024, 2) value_mb
FROM
    gv$pgastat
WHERE
    name IN (
        'total PGA allocated',
        'total PGA used for auto workareas',
        'total PGA inuse',
        'maximum PGA allocated',
        'aggregate PGA target parameter',
        'aggregate PGA auto target',
        'global memory bound',
        'over allocation count'
    )
ORDER BY
    inst_id,
    name;
