SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN session_id FORMAT A20
COLUMN username FORMAT A20
COLUMN sql_id FORMAT A13
COLUMN mb_used FORMAT 999,999,999.99
COLUMN tablespace FORMAT A20

SELECT
    s.inst_id || ':' || s.sid || ',' || s.serial# session_id,
    s.username,
    s.sql_id,
    ROUND(SUM(t.blocks) * ts.block_size / 1024 / 1024, 2) mb_used,
    t.tablespace tablespace
FROM
    gv$tempseg_usage t
    JOIN gv$session s
      ON s.saddr = t.session_addr
     AND s.inst_id = t.inst_id
    JOIN dba_tablespaces ts
      ON ts.tablespace_name = t.tablespace
GROUP BY
    s.inst_id,
    s.sid,
    s.serial#,
    s.username,
    s.sql_id,
    t.tablespace,
    ts.block_size
ORDER BY
    mb_used DESC;
