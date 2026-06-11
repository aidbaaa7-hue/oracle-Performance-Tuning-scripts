SET PAGESIZE 200
SET LINESIZE 300
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN eligible_offload_mb FORMAT 999,999,999,999.99 HEADING 'ELIGIBLE_MB'
COLUMN interconnect_returned_mb FORMAT 999,999,999,999.99 HEADING 'RETURNED_MB'
COLUMN offload_saved_mb FORMAT 999,999,999,999.99 HEADING 'OFFLOAD_SAVED_MB'
COLUMN storage_index_saved_mb FORMAT 999,999,999,999.99 HEADING 'SI_SAVED_MB'
COLUMN offload_eff_pct FORMAT 999.99 HEADING 'OFFLOAD_EFF%'
COLUMN note FORMAT A80

WITH s AS (
    SELECT
        SUM(CASE WHEN name = 'cell physical IO bytes eligible for predicate offload' THEN value ELSE 0 END) eligible_bytes,
        SUM(CASE WHEN name = 'cell physical IO interconnect bytes returned by smart scan' THEN value ELSE 0 END) returned_bytes,
        SUM(CASE WHEN name = 'cell physical IO bytes saved by storage index' THEN value ELSE 0 END) si_saved_bytes
    FROM
        gv$sysstat
)
SELECT
    ROUND(eligible_bytes / 1024 / 1024, 2) eligible_offload_mb,
    ROUND(returned_bytes / 1024 / 1024, 2) interconnect_returned_mb,
    ROUND((eligible_bytes - returned_bytes) / 1024 / 1024, 2) offload_saved_mb,
    ROUND(si_saved_bytes / 1024 / 1024, 2) storage_index_saved_mb,
    ROUND((eligible_bytes - returned_bytes) * 100 / NULLIF(eligible_bytes, 0), 2) offload_eff_pct,
    CASE
        WHEN eligible_bytes = 0 THEN 'No offload-eligible workload observed (or non-Exadata).'
        WHEN (eligible_bytes - returned_bytes) * 100 / NULLIF(eligible_bytes, 0) < 20 THEN 'Low offload efficiency; review SQL predicates/full scans.'
        ELSE 'Smart scan offload appears effective.'
    END note
FROM
    s;
