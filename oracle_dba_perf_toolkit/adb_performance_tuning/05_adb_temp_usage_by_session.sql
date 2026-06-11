SET PAGESIZE 200
SET LINESIZE 300
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN sid_serial FORMAT A15 HEADING 'SID,SERIAL'
COLUMN username FORMAT A20
COLUMN sql_id FORMAT A13
COLUMN temp_mb FORMAT 999,999,999.99
COLUMN tablespace FORMAT A20
COLUMN module FORMAT A25

SELECT
    s.sid || ',' || s.serial# sid_serial,
    s.username,
    s.sql_id,
    ROUND(SUM(t.blocks) * ts.block_size / 1024 / 1024, 2) temp_mb,
    t.tablespace,
    s.module
FROM
    v$tempseg_usage t
    JOIN v$session s
      ON s.saddr = t.session_addr
    JOIN dba_tablespaces ts
      ON ts.tablespace_name = t.tablespace
GROUP BY
    s.sid,
    s.serial#,
    s.username,
    s.sql_id,
    t.tablespace,
    ts.block_size,
    s.module
ORDER BY
    temp_mb DESC;
