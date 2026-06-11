SET PAGESIZE 200
SET LINESIZE 280
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

ACCEPT mins_back NUMBER DEFAULT 60 PROMPT 'Enter minutes to analyze in ASH [60]: '

COLUMN inst_id FORMAT 9999 HEADING 'INST'
COLUMN instance_name FORMAT A10 HEADING 'INST_NAME'
COLUMN sample_minute FORMAT A16
COLUMN sql_id FORMAT A13
COLUMN username FORMAT A20
COLUMN wait_class FORMAT A18
COLUMN event FORMAT A40
COLUMN samples FORMAT 999,999,999
COLUMN on_cpu_samples FORMAT 999,999,999
COLUMN temp_mb FORMAT 999,999,999.99

SELECT
    ash.inst_id,
    i.instance_name,
    TO_CHAR(TRUNC(ash.sample_time, 'MI'), 'YYYY-MM-DD HH24:MI') sample_minute,
    ash.sql_id,
    u.username,
    ash.wait_class,
    ash.event,
    COUNT(*) samples,
    SUM(CASE WHEN ash.session_state = 'ON CPU' THEN 1 ELSE 0 END) on_cpu_samples,
    ROUND(SUM(ash.temp_space_allocated) / 1024 / 1024, 2) temp_mb
FROM
    gv$active_session_history ash
    JOIN gv$instance i
      ON i.inst_id = ash.inst_id
    LEFT JOIN dba_users u ON u.user_id = ash.user_id
WHERE
    ash.sample_time > SYSDATE - (&mins_back / 1440)
    AND ash.sql_id IS NOT NULL
GROUP BY
    ash.inst_id,
    i.instance_name,
    TRUNC(ash.sample_time, 'MI'),
    ash.sql_id,
    u.username,
    ash.wait_class,
    ash.event
ORDER BY
    TRUNC(ash.sample_time, 'MI') DESC,
    ash.inst_id,
    samples DESC;
