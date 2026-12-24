-- 10_performance.sql | Run as: homeworku

-- ===== STEP 1: bulk data (run ONCE) =====
ALTER TRIGGER trg_loan_payment DISABLE;
ALTER TRIGGER trg_account_audit DISABLE;

INSERT INTO Customer (Customer_ID, First_Name, Last_Name, Date_of_Birth, Email)
SELECT 1000 + LEVEL, 'First' || LEVEL, 'Last' || LEVEL,
       DATE '1990-01-01', 'u' || LEVEL || '@mail.com'
FROM dual CONNECT BY LEVEL <= 2000;

INSERT INTO Account (Account_ID, Account_Number, Account_Type, Balance, Branch_ID)
SELECT 1000 + LEVEL, 'ACC-' || (1000 + LEVEL), 'CURRENT', 1000, 1
FROM dual CONNECT BY LEVEL <= 2000;

INSERT INTO Customer_Account
SELECT 1000 + LEVEL, 1000 + LEVEL, 100
FROM dual CONNECT BY LEVEL <= 2000;

INSERT INTO Loan
SELECT 1000 + LEVEL, 100000, 5, 60, DATE '2024-01-01', 'APPROVED', 1000 + LEVEL
FROM dual CONNECT BY LEVEL <= 2000;

INSERT INTO Loan_Payment (Loan_ID, Customer_ID, Account_ID, Payment_Date,
    Payment_Amount, Remaining_Balance, Payment_Status, Late_Fee)
SELECT 1001 + MOD(n, 2000), 1001 + MOD(n, 2000), 1001 + MOD(n, 2000),
       DATE '2024-01-01' + MOD(n, 1000), 100,
       100000 - 100 * CEIL(n / 2000),
       CASE WHEN MOD(n, 47) = 0 THEN 'LATE' ELSE 'PAID' END,
       CASE WHEN MOD(n, 47) = 0 THEN 25 END
FROM (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 100000);

COMMIT;

ALTER TRIGGER trg_loan_payment ENABLE;
ALTER TRIGGER trg_account_audit ENABLE;

BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'LOAN_PAYMENT', cascade => TRUE);
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'LOAN', cascade => TRUE);
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'CUSTOMER', cascade => TRUE);
END;
/

-- ===== STEP 2: plans BEFORE indexes =====
-- 9) payments of one customer
EXPLAIN PLAN FOR
SELECT * FROM Loan_Payment WHERE Customer_ID = 1500 ORDER BY Payment_Date;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- 10) late payments report
EXPLAIN PLAN FOR
SELECT c.Customer_ID, c.First_Name || ' ' || c.Last_Name AS full_name,
       l.Loan_ID, l.Loan_Amount, COUNT(*) AS late_count,
       SUM(p.Late_Fee) AS total_fees, MAX(p.Payment_Date) AS last_late
FROM Loan_Payment p
JOIN Loan l ON l.Loan_ID = p.Loan_ID
JOIN Customer c ON c.Customer_ID = l.Customer_ID
WHERE p.Late_Fee > 0
GROUP BY c.Customer_ID, c.First_Name, c.Last_Name, l.Loan_ID, l.Loan_Amount
ORDER BY total_fees DESC;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ===== STEP 3: create indexes, then run STEP 2 again =====
CREATE INDEX idx_lp_customer ON Loan_Payment (Customer_ID, Payment_Date);
CREATE INDEX idx_lp_late ON Loan_Payment (Late_Fee, Loan_ID, Payment_Date);
CREATE INDEX idx_loan_cover ON Loan (Loan_ID, Customer_ID, Loan_Amount);
CREATE INDEX idx_cust_cover ON Customer (Customer_ID, First_Name, Last_Name);


-- ===== STEP 4: make indexes visible again =====
ALTER INDEX idx_lp_customer VISIBLE;
ALTER INDEX idx_lp_late VISIBLE;
ALTER INDEX idx_loan_cover VISIBLE;
ALTER INDEX idx_cust_cover VISIBLE;

