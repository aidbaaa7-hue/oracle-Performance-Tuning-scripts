SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN file_name FORMAT A80
COLUMN phyrds FORMAT 999,999,999,999
COLUMN phywrts FORMAT 999,999,999,999
COLUMN avg_read_ms FORMAT 999,999,999.99
COLUMN avg_write_ms FORMAT 999,999,999.99

SELECT
    f.inst_id,
    d.name file_name,
    f.phyrds,
    f.phywrts,
    ROUND(f.readtim / NULLIF(f.phyrds, 0), 2) avg_read_ms,
    ROUND(f.writetim / NULLIF(f.phywrts, 0), 2) avg_write_ms
FROM
    gv$filestat f
    JOIN gv$datafile d
      ON d.inst_id = f.inst_id
     AND d.file# = f.file#
ORDER BY
    avg_read_ms DESC,
    avg_write_ms DESC,
    f.inst_id;
