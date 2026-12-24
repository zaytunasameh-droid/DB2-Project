SELECT sid, serial#, username, blocking_session, event, seconds_in_wait
FROM v$session WHERE blocking_session IS NOT NULL;

CREATE OR REPLACE DIRECTORY hw_backup AS
  'C:\Users\Laptop Syria\Desktop\DB2 project\backup';