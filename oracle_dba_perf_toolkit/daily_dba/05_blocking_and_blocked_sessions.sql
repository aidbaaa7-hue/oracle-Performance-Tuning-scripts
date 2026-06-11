SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN blocker FORMAT A20
COLUMN blocked FORMAT A20
COLUMN event FORMAT A35
COLUMN module FORMAT A30
COLUMN sql_id FORMAT A13
COLUMN wait_secs FORMAT 999,999,999

SELECT
    b.inst_id || ':' || b.sid || ',' || b.serial# blocker,
    w.inst_id || ':' || w.sid || ',' || w.serial# blocked,
    w.username,
    w.event,
    w.module,
    w.sql_id,
    w.seconds_in_wait wait_secs
FROM
    gv$session w
    JOIN gv$session b
        ON w.blocking_instance = b.inst_id
       AND w.blocking_session = b.sid
WHERE
    w.blocking_session IS NOT NULL
ORDER BY
    w.seconds_in_wait DESC;
