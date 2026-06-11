SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN filetype_name FORMAT A20
COLUMN small_read_reqs FORMAT 999,999,999,999
COLUMN small_read_serv_ms FORMAT 999,999,999.99
COLUMN small_write_reqs FORMAT 999,999,999,999
COLUMN small_write_serv_ms FORMAT 999,999,999.99

SELECT
    inst_id,
    filetype_name,
    small_read_reqs,
    ROUND(small_read_servicetime, 2) small_read_serv_ms,
    small_write_reqs,
    ROUND(small_write_servicetime, 2) small_write_serv_ms
FROM
    gv$iostat_file
WHERE
    filetype_name IN ('Data File', 'Temp File', 'Log File', 'Control File')
ORDER BY
    small_read_servicetime DESC,
    small_write_servicetime DESC,
    inst_id;
