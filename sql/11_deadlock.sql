-- 11_deadlock.sql | two SQL*Plus sessions as homeworku
-- step 1  (session 1)
UPDATE Account SET Balance = Balance - 500 WHERE Account_ID = 101;
-- step 2  (session 2)
UPDATE Account SET Balance = Balance - 300 WHERE Account_ID = 102;
-- step 3  (session 1) : waits
UPDATE Account SET Balance = Balance + 500 WHERE Account_ID = 102;
-- step 4  (session 2) : deadlock
UPDATE Account SET Balance = Balance + 300 WHERE Account_ID = 101;

-- detection (run as XE_SYS while a session is still waiting)
SELECT sid, serial#, username, blocking_session, event, seconds_in_wait
FROM v$session WHERE blocking_session IS NOT NULL;

-- correct solution: lock accounts in a fixed order
EXEC transfer_money(101, 102, 500);
EXEC transfer_money(102, 101, 300);