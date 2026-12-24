-- 08_triggers_view.sql | Run as: homeworku

-- 3) Card validation
CREATE OR REPLACE TRIGGER trg_card_check
BEFORE INSERT ON Transactions FOR EACH ROW
WHEN (NEW.Card_ID IS NOT NULL)
DECLARE
  v_status  Card.Card_Status%TYPE;
  v_expiry  Card.Expiration_Date%TYPE;
  v_account Card.Account_ID%TYPE;
BEGIN
  SELECT Card_Status, Expiration_Date, Account_ID
    INTO v_status, v_expiry, v_account
    FROM Card WHERE Card_ID = :NEW.Card_ID;

  IF v_expiry < TRUNC(:NEW.Transaction_Date) THEN
    RAISE_APPLICATION_ERROR(-20012, 'Card expired');
  END IF;
  IF v_status <> 'ACTIVE' THEN
    RAISE_APPLICATION_ERROR(-20011, 'Card is not active');
  END IF;
  IF v_account <> :NEW.Sender_Account_ID THEN
    RAISE_APPLICATION_ERROR(-20013, 'Card does not match account');
  END IF;
END;
/

-- 4) Loan payment: remaining balance + deduction
CREATE OR REPLACE TRIGGER trg_loan_payment
BEFORE INSERT ON Loan_Payment FOR EACH ROW
DECLARE
  v_amount    Loan.Loan_Amount%TYPE;
  v_status    Loan.Approval_Status%TYPE;
  v_customer  Loan.Customer_ID%TYPE;
  v_owner     NUMBER;
  v_remaining NUMBER;
BEGIN
  SELECT Loan_Amount, Approval_Status, Customer_ID
    INTO v_amount, v_status, v_customer
    FROM Loan WHERE Loan_ID = :NEW.Loan_ID FOR UPDATE;

  IF v_status <> 'APPROVED' THEN
    RAISE_APPLICATION_ERROR(-20021, 'Loan is not approved');
  END IF;
  IF v_customer <> :NEW.Customer_ID THEN
    RAISE_APPLICATION_ERROR(-20022, 'Loan belongs to another customer');
  END IF;

  SELECT COUNT(*) INTO v_owner FROM Customer_Account
   WHERE Customer_ID = :NEW.Customer_ID AND Account_ID = :NEW.Account_ID;
  IF v_owner = 0 THEN
    RAISE_APPLICATION_ERROR(-20023, 'Account does not belong to customer');
  END IF;

  SELECT v_amount - NVL(SUM(Payment_Amount), 0) INTO v_remaining
    FROM Loan_Payment
   WHERE Loan_ID = :NEW.Loan_ID AND Payment_Status <> 'PENDING';

  IF :NEW.Payment_Status <> 'PENDING' THEN
    IF :NEW.Payment_Amount > v_remaining THEN
      RAISE_APPLICATION_ERROR(-20024, 'Payment exceeds remaining balance');
    END IF;
    UPDATE Account SET Balance = Balance - :NEW.Payment_Amount
     WHERE Account_ID = :NEW.Account_ID AND Balance >= :NEW.Payment_Amount;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20025, 'Insufficient balance');
    END IF;
    v_remaining := v_remaining - :NEW.Payment_Amount;
  END IF;

  :NEW.Remaining_Balance := v_remaining;
END;
/

-- 5) Complex view + INSTEAD OF trigger
CREATE OR REPLACE VIEW v_customer_loan_payments AS
SELECT c.Customer_ID, c.First_Name, c.Last_Name,
       l.Loan_ID, l.Loan_Amount,
       p.Payment_ID, p.Account_ID, p.Payment_Date, p.Payment_Amount,
       p.Remaining_Balance, p.Payment_Status, p.Late_Fee,
       p.Account_Cut_Off_Date
  FROM Customer c
  JOIN Loan l ON l.Customer_ID = c.Customer_ID
  LEFT JOIN Loan_Payment p ON p.Loan_ID = l.Loan_ID;

CREATE OR REPLACE TRIGGER trg_view_payment
INSTEAD OF INSERT ON v_customer_loan_payments FOR EACH ROW
DECLARE
  v_customer Loan.Customer_ID%TYPE;
BEGIN
  SELECT Customer_ID INTO v_customer FROM Loan WHERE Loan_ID = :NEW.Loan_ID;

  -- the base table trigger calculates and deducts (only once)
  INSERT INTO Loan_Payment (Loan_ID, Customer_ID, Account_ID, Payment_Date,
      Payment_Amount, Payment_Status, Late_Fee, Account_Cut_Off_Date)
  VALUES (:NEW.Loan_ID, v_customer, :NEW.Account_ID,
      NVL(:NEW.Payment_Date, SYSDATE), :NEW.Payment_Amount,
      NVL(:NEW.Payment_Status, 'PAID'), :NEW.Late_Fee, :NEW.Account_Cut_Off_Date);
END;
/

-- ===== tests =====
-- card: first succeeds, next three must fail
INSERT INTO Transactions (Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES ('WITHDRAWAL', 50, 101, 1);
INSERT INTO Transactions (Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES ('WITHDRAWAL', 50, 103, 3);
INSERT INTO Transactions (Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES ('WITHDRAWAL', 50, 105, 4);
INSERT INTO Transactions (Transaction_Type, Amount, Sender_Account_ID, Card_ID)
VALUES ('WITHDRAWAL', 50, 101, 2);
ROLLBACK;

-- payment on the table
INSERT INTO Loan_Payment (Loan_ID, Customer_ID, Account_ID, Payment_Amount, Payment_Status)
VALUES (1, 1, 101, 1000, 'PAID');

-- payment through the view
INSERT INTO v_customer_loan_payments (Loan_ID, Account_ID, Payment_Amount)
VALUES (2, 102, 2000);

-- must fail: more than the remaining balance
INSERT INTO v_customer_loan_payments (Loan_ID, Account_ID, Payment_Amount)
VALUES (1, 101, 999999);
COMMIT;

SELECT Loan_ID, Payment_ID, Payment_Amount, Remaining_Balance, Payment_Status
FROM v_customer_loan_payments WHERE Loan_ID IN (1, 2)
ORDER BY Loan_ID, Payment_ID;

SELECT Account_ID, Balance FROM Account WHERE Account_ID IN (101, 102);