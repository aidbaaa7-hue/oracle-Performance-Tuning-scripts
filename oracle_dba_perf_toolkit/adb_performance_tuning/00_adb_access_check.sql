SET SERVEROUTPUT ON
SET FEEDBACK OFF

DECLARE
    l_dummy NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('ADB Access Check (No SYS/X$ direct access expected):');
    DBMS_OUTPUT.PUT_LINE('Note: Autonomous DB users typically cannot query SYS tables directly.');
    DBMS_OUTPUT.PUT_LINE('      These scripts rely on exposed V$ / DBA_HIST views when granted.');

    BEGIN
        EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM v$instance' INTO l_dummy;
        DBMS_OUTPUT.PUT_LINE('  [OK] V$ views are accessible.');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('  [WARN] V$ views are NOT accessible: ' || SQLERRM);
    END;

    BEGIN
        EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM dba_hist_snapshot' INTO l_dummy;
        DBMS_OUTPUT.PUT_LINE('  [OK] DBA_HIST_* (AWR) views are accessible.');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('  [WARN] DBA_HIST_* (AWR) views are NOT accessible: ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE('If warnings appear, run as ADMIN (or user with required data-dictionary privileges).');
END;
/

SET FEEDBACK ON
