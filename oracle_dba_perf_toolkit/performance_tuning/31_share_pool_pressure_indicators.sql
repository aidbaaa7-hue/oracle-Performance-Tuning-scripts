SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN namespace FORMAT A20
COLUMN pins FORMAT 999,999,999,999
COLUMN reloads FORMAT 999,999,999,999
COLUMN invalidations FORMAT 999,999,999,999
COLUMN reload_pct FORMAT 999.99

SELECT
    inst_id,
    namespace,
    pins,
    reloads,
    invalidations,
    ROUND(reloads * 100 / NULLIF(pins, 0), 2) reload_pct
FROM
    gv$librarycache
ORDER BY
    reload_pct DESC,
    invalidations DESC,
    inst_id;
