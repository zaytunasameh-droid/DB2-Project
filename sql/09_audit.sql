-- 09_audit.sql | Run as: homeworku

-- 6) Generic audit table (used here for Account)
CREATE TABLE Audit_Log (
  Log_ID     NUMBER PRIMARY KEY,
  Table_Name VARCHAR2(30) NOT NULL,
  Record_ID  NUMBER NOT NULL,
  Operation  VARCHAR2(6) NOT NULL,
  Changed_At TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  Changed_By VARCHAR2(30) NOT NULL,
  Old_Values VARCHAR2(4000),
  New_Values VARCHAR2(4000));

CREATE SEQUENCE seq_audit;

CREATE OR REPLACE TRIGGER trg_account_audit
AFTER INSERT OR UPDATE OR DELETE ON Account FOR EACH ROW
DECLARE
  j      PLJSON;
  v_old  VARCHAR2(4000);
  v_new  VARCHAR2(4000);
  v_op   VARCHAR2(6);
  v_id   NUMBER;
BEGIN
  v_op := CASE WHEN INSERTING THEN 'INSERT'
               WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  v_id := NVL(:NEW.Account_ID, :OLD.Account_ID);

  IF UPDATING OR DELETING THEN
    j := PLJSON();
    j.put('Account_ID', :OLD.Account_ID);
    j.put('Account_Number', :OLD.Account_Number);
    j.put('Account_Type', :OLD.Account_Type);
    j.put('Balance', :OLD.Balance);
    j.put('Opening_Date', TO_CHAR(:OLD.Opening_Date, 'YYYY-MM-DD'));
    j.put('Branch_ID', :OLD.Branch_ID);
    v_old := j.to_char(FALSE);
  END IF;

  IF INSERTING OR UPDATING THEN
    j := PLJSON();
    j.put('Account_ID', :NEW.Account_ID);
    j.put('Account_Number', :NEW.Account_Number);
    j.put('Account_Type', :NEW.Account_Type);
    j.put('Balance', :NEW.Balance);
    j.put('Opening_Date', TO_CHAR(:NEW.Opening_Date, 'YYYY-MM-DD'));
    j.put('Branch_ID', :NEW.Branch_ID);
    v_new := j.to_char(FALSE);
  END IF;

  INSERT INTO Audit_Log (Log_ID, Table_Name, Record_ID, Operation,
                         Changed_By, Old_Values, New_Values)
  VALUES (seq_audit.NEXTVAL, 'ACCOUNT', v_id, v_op, USER, v_old, v_new);
END;
/

-- tests
UPDATE Account SET Balance = Balance + 20000 WHERE Account_ID = 106;
UPDATE Account SET Balance = Balance + 500 WHERE Account_ID = 103;
INSERT INTO Account VALUES (107,'ACC-107','CURRENT',100,SYSDATE,1);
DELETE FROM Account WHERE Account_ID = 107;
COMMIT;

SELECT Log_ID, Record_ID, Operation, Changed_By,
       TO_CHAR(Changed_At, 'YYYY-MM-DD HH24:MI:SS') AS changed_at,
       Old_Values, New_Values
FROM Audit_Log ORDER BY Log_ID;

-- 7) Updates that increased the balance by more than 10,000
SELECT Log_ID, Record_ID AS account_id, Changed_By, TO_CHAR(Changed_At, 'YYYY-MM-DD HH24:MI:SS') AS changed_at,
       old_balance, new_balance, new_balance - old_balance AS increase
FROM (
  SELECT Log_ID, Record_ID, Changed_By, Changed_At,
    TO_NUMBER(REGEXP_SUBSTR(Old_Values, '"Balance":([0-9.]+)', 1, 1, NULL, 1),
      '999999999999999D99', 'NLS_NUMERIC_CHARACTERS=.,') AS old_balance,
    TO_NUMBER(REGEXP_SUBSTR(New_Values, '"Balance":([0-9.]+)', 1, 1, NULL, 1),
      '999999999999999D99', 'NLS_NUMERIC_CHARACTERS=.,') AS new_balance
  FROM Audit_Log
  WHERE Table_Name = 'ACCOUNT' AND Operation = 'UPDATE')
WHERE new_balance - old_balance > 10000;