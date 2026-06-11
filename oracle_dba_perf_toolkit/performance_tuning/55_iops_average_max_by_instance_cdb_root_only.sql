SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

PROMPT This script must be run in CDB$ROOT.
BEGIN
    IF SYS_CONTEXT('USERENV', 'CON_NAME') <> 'CDB$ROOT' THEN
        RAISE_APPLICATION_ERROR(-20001, 'Run 55_iops_average_max_by_instance_cdb_root_only.sql in CDB$ROOT');
    END IF;
END;
/

ACCEPT p_from CHAR PROMPT 'Enter start time (dd.mm.yyyy-hh24:mi): '
ACCEPT p_to   CHAR PROMPT 'Enter end time   (dd.mm.yyyy-hh24:mi): '
DEFINE from_ts = '&&p_from'
DEFINE to_ts   = '&&p_to'
UNDEFINE p_from
UNDEFINE p_to

COLUMN snap_id FORMAT 9999999 HEADING 'SNAP_ID'
COLUMN begin_time FORMAT A16 HEADING 'BEGIN_TIME'
COLUMN instance_number FORMAT 9999 HEADING 'INST'
COLUMN metric_name FORMAT A42 HEADING 'METRIC_NAME'
COLUMN average FORMAT 999,999.9 HEADING 'AVERAGE'
COLUMN maxval FORMAT 999,999.9 HEADING 'MAXVAL'
COLUMN avg_value FORMAT 999,999,999.9 HEADING 'SUM_AVG'
COLUMN max_value FORMAT 999,999,999.9 HEADING 'SUM_MAX'
COLUMN max_mb FORMAT 999,999,999.9 HEADING 'MAX_MB/S'

PROMPT
PROMPT Instance Average and Max values IO per Sec
SELECT
    su.snap_id,
    TO_CHAR(su.begin_time, 'dd-mm-yyyy-hh24:mi') begin_time,
    su.instance_number,
    su.metric_name,
    su.average,
    su.maxval
FROM
    dba_hist_sysmetric_summary su
WHERE
    su.begin_time BETWEEN TO_DATE('&&from_ts', 'dd.mm.yyyy-hh24:mi')
                      AND TO_DATE('&&to_ts', 'dd.mm.yyyy-hh24:mi')
    AND su.metric_name IN (
        'Physical Read Total IO Requests Per Sec',
        'Physical Write Total IO Requests Per Sec'
    )
ORDER BY
    su.metric_name,
    su.snap_id,
    su.instance_number;

PROMPT
PROMPT Database Sum of all instances per sec (IOPS sum of average and max)
WITH snap_time AS (
    SELECT
        dbid,
        snap_id,
        MIN(begin_interval_time) begin_interval_time
    FROM
        dba_hist_snapshot
    GROUP BY
        dbid,
        snap_id
)
SELECT
    su.snap_id,
    TO_CHAR(st.begin_interval_time, 'dd.mm.yyyy-hh24:mi') starttime,
    su.metric_name,
    SUM(su.average) avg_value,
    SUM(su.maxval) max_value
FROM
    dba_hist_sysmetric_summary su
    JOIN snap_time st
      ON st.dbid = su.dbid
     AND st.snap_id = su.snap_id
WHERE
    su.begin_time BETWEEN TO_DATE('&&from_ts', 'dd.mm.yyyy-hh24:mi')
                      AND TO_DATE('&&to_ts', 'dd.mm.yyyy-hh24:mi')
    AND su.metric_name IN (
        'Physical Read Total IO Requests Per Sec',
        'Physical Write Total IO Requests Per Sec'
    )
GROUP BY
    su.snap_id,
    st.begin_interval_time,
    su.metric_name
ORDER BY
    su.snap_id,
    su.metric_name;

PROMPT
PROMPT IOPS Sum of Maximum
WITH snap_time AS (
    SELECT
        dbid,
        snap_id,
        MIN(begin_interval_time) begin_interval_time
    FROM
        dba_hist_snapshot
    GROUP BY
        dbid,
        snap_id
)
SELECT
    su.snap_id,
    TO_CHAR(st.begin_interval_time, 'dd.mm.yyyy-hh24:mi') starttime,
    su.metric_name,
    SUM(su.maxval) max_value
FROM
    dba_hist_sysmetric_summary su
    JOIN snap_time st
      ON st.dbid = su.dbid
     AND st.snap_id = su.snap_id
WHERE
    su.begin_time BETWEEN TO_DATE('&&from_ts', 'dd.mm.yyyy-hh24:mi')
                      AND TO_DATE('&&to_ts', 'dd.mm.yyyy-hh24:mi')
    AND su.metric_name IN (
        'Physical Read Total IO Requests Per Sec',
        'Physical Write Total IO Requests Per Sec'
    )
GROUP BY
    su.snap_id,
    st.begin_interval_time,
    su.metric_name
ORDER BY
    su.snap_id,
    su.metric_name;

PROMPT
PROMPT MB Sum of Maximum
WITH snap_time AS (
    SELECT
        dbid,
        snap_id,
        MIN(begin_interval_time) begin_interval_time
    FROM
        dba_hist_snapshot
    GROUP BY
        dbid,
        snap_id
)
SELECT
    su.snap_id,
    TO_CHAR(st.begin_interval_time, 'dd.mm.yyyy-hh24:mi') starttime,
    su.metric_name,
    ROUND(SUM(su.maxval) / (1024 * 1024), 2) max_mb
FROM
    dba_hist_sysmetric_summary su
    JOIN snap_time st
      ON st.dbid = su.dbid
     AND st.snap_id = su.snap_id
WHERE
    su.begin_time BETWEEN TO_DATE('&&from_ts', 'dd.mm.yyyy-hh24:mi')
                      AND TO_DATE('&&to_ts', 'dd.mm.yyyy-hh24:mi')
    AND (
        su.metric_name LIKE 'Physical Read Total Byte%'
        OR su.metric_name LIKE 'Physical Write Total Byte%'
    )
GROUP BY
    su.snap_id,
    st.begin_interval_time,
    su.metric_name
ORDER BY
    su.snap_id,
    su.metric_name;

UNDEFINE from_ts
UNDEFINE to_ts
