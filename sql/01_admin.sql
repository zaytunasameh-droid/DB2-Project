-- 01_admin.sql   |   Run as: XE_SYS (SYSDBA)

-- ===== 1) Tablespace =====
CREATE TABLESPACE homeworkts
DATAFILE
  'D:\ORACLE\APP\ORACLE\ORADATA\XE\homeworkts01.dbf' SIZE 334M
    AUTOEXTEND ON NEXT 10M MAXSIZE 667M,
  'D:\ORACLE\APP\ORACLE\ORADATA\XE\homeworkts02.dbf' SIZE 333M
    AUTOEXTEND ON NEXT 10M MAXSIZE 667M,
  'D:\ORACLE\APP\ORACLE\ORADATA\XE\homeworkts03.dbf' SIZE 333M
    AUTOEXTEND ON NEXT 10M MAXSIZE 666M;

SELECT file_name, ROUND(bytes/1024/1024) AS size_mb,
       ROUND(maxbytes/1024/1024) AS max_mb, autoextensible
FROM dba_data_files WHERE tablespace_name = 'HOMEWORKTS';

-- ===== 2) Control files (run in SQL*Plus, not here) =====
-- sqlplus / as sysdba
-- SHUTDOWN IMMEDIATE;
-- STARTUP MOUNT;
-- SELECT name, status FROM v$controlfile;
-- ALTER DATABASE OPEN;

-- ===== 3) Memory components =====
SELECT component, ROUND(current_size/1024/1024) AS size_mb
FROM v$memory_dynamic_components
WHERE current_size > 0;

-- ===== 4) Temporary tablespace =====
CREATE TEMPORARY TABLESPACE homeworktemp
  TEMPFILE 'D:\ORACLE\APP\ORACLE\ORADATA\XE\homeworktemp01.dbf' SIZE 200M;

ALTER DATABASE DEFAULT TEMPORARY TABLESPACE homeworktemp;

SELECT property_value FROM database_properties
WHERE property_name = 'DEFAULT_TEMP_TABLESPACE';

-- ===== 5) Profile =====
ALTER SYSTEM SET resource_limit = TRUE;

CREATE PROFILE homeworkpf LIMIT
  PASSWORD_LIFE_TIME    30
  PASSWORD_GRACE_TIME   0
  FAILED_LOGIN_ATTEMPTS 3
  PASSWORD_LOCK_TIME    1
  IDLE_TIME             15
  SESSIONS_PER_USER     2;

SELECT resource_name, limit FROM dba_profiles
WHERE profile = 'HOMEWORKPF';

