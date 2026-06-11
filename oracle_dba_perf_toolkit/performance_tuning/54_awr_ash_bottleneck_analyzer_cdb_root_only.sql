SET PAGESIZE 200
SET LINESIZE 320
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 54_awr_ash_bottleneck_analyzer_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT hours_back NUMBER DEFAULT 24 PROMPT 'Analyze last N hours [24]: '
DEFINE p_hours_back = '&&hours_back'
UNDEFINE hours_back

PROMPT
PROMPT ===== AWR/ASH BOTTLENECK ANALYZER =====
PROMPT Window (hours): &&p_hours_back
PROMPT

PROMPT ----- Section 1: Top Wait Classes (ASH) -----
COLUMN wait_class FORMAT A25
COLUMN samples FORMAT 999,999,999,999
SELECT *
FROM (
    SELECT
        a.wait_class,
        COUNT(*) samples
    FROM
        dba_hist_active_sess_history a
    WHERE
        a.sample_time > SYSDATE - (TO_NUMBER('&&p_hours_back') / 24)
    GROUP BY
        a.wait_class
    ORDER BY
        COUNT(*) DESC
)
WHERE ROWNUM <= 10;

PROMPT
PROMPT ----- Section 2: Top Wait Events (ASH) -----
COLUMN event FORMAT A70
COLUMN samples FORMAT 999,999,999,999
SELECT *
FROM (
    SELECT
        NVL(a.event, 'ON CPU') event,
        COUNT(*) samples
    FROM
        dba_hist_active_sess_history a
    WHERE
        a.sample_time > SYSDATE - (TO_NUMBER('&&p_hours_back') / 24)
    GROUP BY
        NVL(a.event, 'ON CPU')
    ORDER BY
        COUNT(*) DESC
)
WHERE ROWNUM <= 15;

PROMPT
PROMPT ----- Section 3: Top SQL by Elapsed Time (AWR SQLSTAT) -----
COLUMN sql_id FORMAT A13
COLUMN elapsed_sec FORMAT 999,999,999,999.99
COLUMN cpu_sec FORMAT 999,999,999,999.99
COLUMN io_sec FORMAT 999,999,999,999.99
COLUMN execs FORMAT 999,999,999,999
COLUMN avg_ms_per_exec FORMAT 999,999,999.99
SELECT *
FROM (
    SELECT
        st.sql_id,
        ROUND(SUM(st.elapsed_time_delta) / 1000000, 2) elapsed_sec,
        ROUND(SUM(st.cpu_time_delta) / 1000000, 2) cpu_sec,
        ROUND(SUM(st.iowait_delta) / 1000000, 2) io_sec,
        SUM(st.executions_delta) execs,
        ROUND((SUM(st.elapsed_time_delta) / NULLIF(SUM(st.executions_delta), 0)) / 1000, 2) avg_ms_per_exec
    FROM
        dba_hist_sqlstat st
        JOIN dba_hist_snapshot sn
          ON sn.dbid = st.dbid
         AND sn.instance_number = st.instance_number
         AND sn.snap_id = st.snap_id
    WHERE
        sn.begin_interval_time > SYSDATE - (TO_NUMBER('&&p_hours_back') / 24)
    GROUP BY
        st.sql_id
    ORDER BY
        SUM(st.elapsed_time_delta) DESC
)
WHERE ROWNUM <= 15;

PROMPT
PROMPT ----- Section 4: Top SQL Text (for above heavy SQL) -----
COLUMN sql_id FORMAT A13
COLUMN sql_text FORMAT A120
SELECT
    t.sql_id,
    REGEXP_REPLACE(DBMS_LOB.SUBSTR(t.sql_text, 120, 1), '[[:space:]]+', ' ') sql_text
FROM
    dba_hist_sqltext t
WHERE
    t.sql_id IN (
        SELECT sql_id
        FROM (
            SELECT
                st.sql_id,
                SUM(st.elapsed_time_delta) elapsed_us
            FROM
                dba_hist_sqlstat st
                JOIN dba_hist_snapshot sn
                  ON sn.dbid = st.dbid
                 AND sn.instance_number = st.instance_number
                 AND sn.snap_id = st.snap_id
            WHERE
                sn.begin_interval_time > SYSDATE - (TO_NUMBER('&&p_hours_back') / 24)
            GROUP BY
                st.sql_id
            ORDER BY
                elapsed_us DESC
        )
        WHERE ROWNUM <= 15
    );

PROMPT
PROMPT ----- Section 5: Undo Error Indicators (AWR UNDOSTAT) -----
COLUMN ora1555_cnt FORMAT 999,999,999,999
COLUMN undo_nospace_cnt FORMAT 999,999,999,999
COLUMN max_query_sec FORMAT 999,999,999,999
SELECT
    NVL(SUM(ssolderrcnt), 0) ora1555_cnt,
    NVL(SUM(nospaceerrcnt), 0) undo_nospace_cnt,
    NVL(MAX(maxquerylen), 0) max_query_sec
FROM
    dba_hist_undostat
WHERE
    begin_time > SYSDATE - (TO_NUMBER('&&p_hours_back') / 24);

PROMPT
PROMPT ----- Section 6: AWR System Time Split (DB Time vs DB CPU) -----
COLUMN instance_number FORMAT 9999 HEADING 'INST'
COLUMN db_time_sec FORMAT 999,999,999,999.99
COLUMN db_cpu_sec FORMAT 999,999,999,999.99
COLUMN db_wait_sec FORMAT 999,999,999,999.99
COLUMN db_wait_pct FORMAT 999.99
SELECT
    x.instance_number,
    ROUND(SUM(x.db_time_delta) / 1000000, 2) db_time_sec,
    ROUND(SUM(x.db_cpu_delta) / 1000000, 2) db_cpu_sec,
    ROUND((SUM(x.db_time_delta) - SUM(x.db_cpu_delta)) / 1000000, 2) db_wait_sec,
    ROUND((SUM(x.db_time_delta) - SUM(x.db_cpu_delta)) * 100 / NULLIF(SUM(x.db_time_delta), 0), 2) db_wait_pct
FROM (
    SELECT
        t.instance_number,
        t.snap_id,
        MAX(CASE WHEN t.stat_name = 'DB time' THEN t.value END)
          - LAG(MAX(CASE WHEN t.stat_name = 'DB time' THEN t.value END))
            OVER (PARTITION BY t.dbid, t.instance_number ORDER BY t.snap_id) db_time_delta,
        MAX(CASE WHEN t.stat_name = 'DB CPU' THEN t.value END)
          - LAG(MAX(CASE WHEN t.stat_name = 'DB CPU' THEN t.value END))
            OVER (PARTITION BY t.dbid, t.instance_number ORDER BY t.snap_id) db_cpu_delta
    FROM
        dba_hist_sys_time_model t
        JOIN dba_hist_snapshot sn
          ON sn.dbid = t.dbid
         AND sn.instance_number = t.instance_number
         AND sn.snap_id = t.snap_id
    WHERE
        sn.begin_interval_time > SYSDATE - (TO_NUMBER('&&p_hours_back') / 24)
        AND t.stat_name IN ('DB time', 'DB CPU')
    GROUP BY
        t.dbid,
        t.instance_number,
        t.snap_id
) x
WHERE
    x.db_time_delta IS NOT NULL
GROUP BY
    x.instance_number
ORDER BY
    x.instance_number;

UNDEFINE p_hours_back
