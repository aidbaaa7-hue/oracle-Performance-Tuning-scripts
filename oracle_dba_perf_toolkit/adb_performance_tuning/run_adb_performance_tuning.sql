PROMPT ADB Performance Tuning Kit
PROMPT Run as ADB ADMIN (or user with V$ / DBA_HIST access).
PROMPT Note: Direct SYS/X$ object access is restricted in Autonomous Database.
PROMPT
@00_adb_access_check.sql
PROMPT
PROMPT Running scripts...

@01_adb_current_db_response_metrics.sql
@02_adb_top_sql_response_speed.sql
@03_adb_current_wait_profile_ash.sql
@04_adb_top_wait_events.sql
@05_adb_temp_usage_by_session.sql
@06_adb_undo_risk_active_sql.sql
@07_adb_alert_log_errors_last_n_hours.sql
@08_adb_historical_db_response_metrics.sql
@09_adb_historical_sql_response_for_sql_id.sql
@10_adb_ash_bottleneck_analyzer.sql
@11_adb_executive_summary.sql
