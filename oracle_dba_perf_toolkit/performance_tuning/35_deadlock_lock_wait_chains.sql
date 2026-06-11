SET PAGESIZE 200
SET LINESIZE 300
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN blocker FORMAT A20
COLUMN waiter FORMAT A20
COLUMN wait_event FORMAT A35
COLUMN wait_class FORMAT A15
COLUMN waiter_sql_id FORMAT A13
COLUMN blocker_sql_id FORMAT A13
COLUMN waiter_module FORMAT A22
COLUMN blocker_module FORMAT A22

SELECT
    b.inst_id || ':' || b.sid || ',' || b.serial# blocker,
    w.inst_id || ':' || w.sid || ',' || w.serial# waiter,
    w.event wait_event,
    w.wait_class,
    w.sql_id waiter_sql_id,
    b.sql_id blocker_sql_id,
    w.module waiter_module,
    b.module blocker_module
FROM
    gv$session w
    JOIN gv$session b
      ON b.inst_id = w.blocking_instance
     AND b.sid = w.blocking_session
WHERE
    w.blocking_session IS NOT NULL
ORDER BY
    w.seconds_in_wait DESC;
