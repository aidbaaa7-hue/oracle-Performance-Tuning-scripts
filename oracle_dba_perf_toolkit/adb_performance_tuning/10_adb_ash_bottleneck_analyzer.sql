SET PAGESIZE 200
SET LINESIZE 300
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

ACCEPT hours_back NUMBER DEFAULT 24 PROMPT 'Analyze last N hours [24]: '
DEFINE p_hours_back = '&&hours_back'
UNDEFINE hours_back

PROMPT
PROMPT ===== ADB ASH BOTTLENECK ANALYZER =====
PROMPT

PROMPT --- Top Wait Classes ---
COLUMN wait_class FORMAT A25
COLUMN samples FORMAT 999,999,999,999
SELECT *
FROM (
    SELECT wait_class, COUNT(*) samples
    FROM v$active_session_history
    WHERE sample_time > SYSDATE - (TO_NUMBER('&&p_hours_back') / 24)
    GROUP BY wait_class
    ORDER BY COUNT(*) DESC
)
WHERE ROWNUM <= 10;

PROMPT
PROMPT --- Top Wait Events ---
COLUMN event FORMAT A70
COLUMN samples FORMAT 999,999,999,999
SELECT *
FROM (
    SELECT NVL(event, 'ON CPU') event, COUNT(*) samples
    FROM v$active_session_history
    WHERE sample_time > SYSDATE - (TO_NUMBER('&&p_hours_back') / 24)
    GROUP BY NVL(event, 'ON CPU')
    ORDER BY COUNT(*) DESC
)
WHERE ROWNUM <= 15;

PROMPT
PROMPT --- Top SQL by ASH Samples ---
COLUMN sql_id FORMAT A13
COLUMN samples FORMAT 999,999,999,999
SELECT *
FROM (
    SELECT sql_id, COUNT(*) samples
    FROM v$active_session_history
    WHERE sample_time > SYSDATE - (TO_NUMBER('&&p_hours_back') / 24)
      AND sql_id IS NOT NULL
    GROUP BY sql_id
    ORDER BY COUNT(*) DESC
)
WHERE ROWNUM <= 15;

UNDEFINE p_hours_back
