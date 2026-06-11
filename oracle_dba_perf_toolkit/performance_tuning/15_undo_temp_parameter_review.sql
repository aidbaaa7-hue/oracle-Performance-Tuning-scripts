SET PAGESIZE 200
SET LINESIZE 240
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN name FORMAT A35
COLUMN value FORMAT A40
COLUMN isdefault FORMAT A10
COLUMN issys_modifiable FORMAT A15

SELECT
    inst_id,
    name,
    value,
    isdefault,
    issys_modifiable
FROM
    gv$parameter
WHERE
    name IN (
        'undo_management',
        'undo_tablespace',
        'undo_retention',
        'temp_undo_enabled',
        'pga_aggregate_target',
        'pga_aggregate_limit',
        'workarea_size_policy'
    )
ORDER BY
    name,
    inst_id;
