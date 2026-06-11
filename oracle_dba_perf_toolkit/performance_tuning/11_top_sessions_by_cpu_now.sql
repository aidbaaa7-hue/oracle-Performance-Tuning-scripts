SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN session_id FORMAT A20
COLUMN username FORMAT A20
COLUMN module FORMAT A30
COLUMN sql_id FORMAT A13
COLUMN cpu_sec FORMAT 999,999,999.99

SELECT *
FROM (
    SELECT
        s.inst_id || ':' || s.sid || ',' || s.serial# session_id,
        s.username,
        s.module,
        s.sql_id,
        ROUND(tm.value / 1000000, 2) cpu_sec
    FROM
        gv$session s
        JOIN gv$sess_time_model tm
          ON tm.inst_id = s.inst_id
         AND tm.sid = s.sid
    WHERE
        tm.stat_name = 'DB CPU'
        AND s.type = 'USER'
    ORDER BY
        tm.value DESC
)
WHERE
    ROWNUM <= 30;
