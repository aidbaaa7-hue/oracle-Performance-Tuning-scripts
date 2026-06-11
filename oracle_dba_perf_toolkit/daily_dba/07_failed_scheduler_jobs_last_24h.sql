SET PAGESIZE 200
SET LINESIZE 260
SET TRIMSPOOL ON
SET VERIFY OFF
SET FEEDBACK ON
SET TAB OFF

COLUMN owner FORMAT A20
COLUMN job_name FORMAT A35
COLUMN status FORMAT A12
COLUMN actual_start_date FORMAT A20
COLUMN run_duration FORMAT A16
COLUMN additional_info FORMAT A80

SELECT
    owner,
    job_name,
    status,
    TO_CHAR(actual_start_date, 'YYYY-MM-DD HH24:MI:SS') actual_start_date,
    run_duration,
    additional_info
FROM
    dba_scheduler_job_run_details
WHERE
    actual_start_date > SYSDATE - 1
    AND status <> 'SUCCEEDED'
ORDER BY
    actual_start_date DESC;
