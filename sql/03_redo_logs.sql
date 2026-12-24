-- 03_redo_logs.sql   |   Run as: XE_SYS
-- 8) Redo log switch
SELECT group#, sequence#, bytes/1024/1024 AS size_mb, members, status
FROM v$log ORDER BY group#;

SELECT group#, member FROM v$logfile ORDER BY group#;

ALTER SYSTEM SWITCH LOGFILE;

SELECT group#, sequence#, bytes/1024/1024 AS size_mb, members, status
FROM v$log ORDER BY group#;