-- 07_function_procedure.sql | Run as: homeworku
SET SERVEROUTPUT ON

-- 1) Net balance = owned share of balances - unpaid loans
CREATE OR REPLACE FUNCTION get_net_balance(p_customer_id NUMBER)
RETURN NUMBER IS
  v_id     Customer.Customer_ID%TYPE;
  v_assets NUMBER;
  v_debts  NUMBER;
BEGIN
  SELECT Customer_ID INTO v_id FROM Customer
   WHERE Customer_ID = p_customer_id;

  SELECT NVL(SUM(a.Balance * ca.Ownership_Share / 100), 0) INTO v_assets
    FROM Customer_Account ca
    JOIN Account a ON a.Account_ID = ca.Account_ID
   WHERE ca.Customer_ID = p_customer_id;

  SELECT NVL(SUM(l.Loan_Amount -
           NVL((SELECT SUM(p.Payment_Amount) FROM Loan_Payment p
                 WHERE p.Loan_ID = l.Loan_ID
                   AND p.Payment_Status <> 'PENDING'), 0)), 0)
    INTO v_debts
    FROM Loan l
   WHERE l.Customer_ID = p_customer_id
     AND l.Approval_Status = 'APPROVED';

  RETURN v_assets - v_debts;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20010, 'Customer not found');
END;
/

SELECT Customer_ID, First_Name || ' ' || Last_Name AS full_name,
       get_net_balance(Customer_ID) AS net_balance
FROM Customer ORDER BY Customer_ID;

-- 2) Internal transfer
CREATE OR REPLACE PROCEDURE transfer_money(
  p_from NUMBER, p_to NUMBER, p_amount NUMBER) IS
  v_id      Account.Account_ID%TYPE;
  v_balance Account.Balance%TYPE;
BEGIN
  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'Invalid amount');
  END IF;
  IF p_from = p_to THEN
    RAISE_APPLICATION_ERROR(-20002, 'Same account');
  END IF;

  -- lock both rows in a fixed order to avoid deadlock
  SELECT Account_ID INTO v_id FROM Account
   WHERE Account_ID = LEAST(p_from, p_to) FOR UPDATE;
  SELECT Account_ID INTO v_id FROM Account
   WHERE Account_ID = GREATEST(p_from, p_to) FOR UPDATE;

  SELECT Balance INTO v_balance FROM Account WHERE Account_ID = p_from;
  IF v_balance < p_amount THEN
    RAISE_APPLICATION_ERROR(-20003, 'Insufficient balance');
  END IF;

  UPDATE Account SET Balance = Balance - p_amount WHERE Account_ID = p_from;
  UPDATE Account SET Balance = Balance + p_amount WHERE Account_ID = p_to;

  INSERT INTO Transactions (Transaction_Type, Transaction_Date, Amount,
       Description, Sender_Account_ID, Receiver_Account_ID)
  VALUES ('TRANSFER', SYSDATE, p_amount, 'Internal transfer', p_from, p_to);
  COMMIT;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK;
    RAISE_APPLICATION_ERROR(-20004, 'Account not found');
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE;
END;
/

-- tests: the first succeeds, the other four must fail
EXEC transfer_money(101, 102, 500);
EXEC transfer_money(101, 102, -5);
EXEC transfer_money(101, 101, 100);
EXEC transfer_money(105, 101, 100000);
EXEC transfer_money(101, 999, 100);

SELECT Account_ID, Balance FROM Account WHERE Account_ID IN (101, 102);