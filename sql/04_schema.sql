-- 04_schema.sql

-- ===== PART A | Run as: XE_SYS =====
-- needed later for IDs and triggers (11g has no IDENTITY)
GRANT CREATE SEQUENCE, CREATE TRIGGER TO homeworku;

-- ===== PART B | Run as: homeworku =====
CREATE TABLE Branch (
  Branch_ID   NUMBER PRIMARY KEY,
  Branch_Code VARCHAR2(10) NOT NULL UNIQUE,
  Address     VARCHAR2(100) NOT NULL,
  Phone       VARCHAR2(20));

CREATE TABLE Customer (
  Customer_ID   NUMBER PRIMARY KEY,
  First_Name    VARCHAR2(30) NOT NULL,
  Last_Name     VARCHAR2(30) NOT NULL,
  Date_of_Birth DATE NOT NULL,
  Address       VARCHAR2(100),
  Phone         VARCHAR2(20),
  Email         VARCHAR2(60) UNIQUE);

CREATE TABLE Employee (
  Employee_ID NUMBER PRIMARY KEY,
  First_Name  VARCHAR2(30) NOT NULL,
  Last_Name   VARCHAR2(30) NOT NULL,
  Position    VARCHAR2(30) NOT NULL,
  Branch_ID   NUMBER NOT NULL REFERENCES Branch);

CREATE TABLE Account (
  Account_ID     NUMBER PRIMARY KEY,
  Account_Number VARCHAR2(20) NOT NULL UNIQUE,
  Account_Type   VARCHAR2(10) NOT NULL CHECK (Account_Type IN ('SAVINGS','CURRENT')),
  Balance        NUMBER(15,2) DEFAULT 0 NOT NULL CHECK (Balance >= 0),
  Opening_Date   DATE DEFAULT SYSDATE NOT NULL,
  Branch_ID      NUMBER NOT NULL REFERENCES Branch);

CREATE TABLE Customer_Account (
  Customer_ID     NUMBER NOT NULL REFERENCES Customer,
  Account_ID      NUMBER NOT NULL REFERENCES Account,
  Ownership_Share NUMBER(5,2) NOT NULL CHECK (Ownership_Share > 0 AND Ownership_Share <= 100),
  PRIMARY KEY (Customer_ID, Account_ID));

CREATE TABLE Card (
  Card_ID         NUMBER PRIMARY KEY,
  Card_Number     VARCHAR2(20) NOT NULL UNIQUE,
  Card_Type       VARCHAR2(10) NOT NULL CHECK (Card_Type IN ('DEBIT','CREDIT')),
  Expiration_Date DATE NOT NULL,
  CVV_Code        VARCHAR2(4) NOT NULL,
  Issue_Date      DATE NOT NULL,
  Card_Status     VARCHAR2(10) NOT NULL CHECK (Card_Status IN ('ACTIVE','BLOCKED','EXPIRED')),
  Account_ID      NUMBER NOT NULL REFERENCES Account,
  Customer_ID     NUMBER NOT NULL REFERENCES Customer);

CREATE TABLE Loan (
  Loan_ID          NUMBER PRIMARY KEY,
  Loan_Amount      NUMBER(15,2) NOT NULL CHECK (Loan_Amount > 0),
  Interest_Rate    NUMBER(5,2) NOT NULL,
  Term             NUMBER NOT NULL,
  Application_Date DATE NOT NULL,
  Approval_Status  VARCHAR2(10) NOT NULL CHECK (Approval_Status IN ('PENDING','APPROVED','REJECTED')),
  Customer_ID      NUMBER NOT NULL REFERENCES Customer);

CREATE TABLE Loan_Payment (
  Payment_ID           NUMBER PRIMARY KEY,
  Loan_ID              NUMBER NOT NULL REFERENCES Loan,
  Customer_ID          NUMBER NOT NULL REFERENCES Customer,
  Account_ID           NUMBER NOT NULL REFERENCES Account,
  Payment_Date         DATE DEFAULT SYSDATE NOT NULL,
  Payment_Amount       NUMBER(15,2) NOT NULL CHECK (Payment_Amount > 0),
  Remaining_Balance    NUMBER(15,2),
  Payment_Status       VARCHAR2(10) NOT NULL CHECK (Payment_Status IN ('PAID','LATE','PENDING')),
  Late_Fee             NUMBER(10,2),
  Account_Cut_Off_Date DATE);

CREATE TABLE External_Customer (
  ECustomer_ID   NUMBER PRIMARY KEY,
  First_Name     VARCHAR2(30) NOT NULL,
  Last_Name      VARCHAR2(30) NOT NULL,
  Bank_Name      VARCHAR2(50) NOT NULL,
  IBAN_Number    VARCHAR2(34),
  Account_Number VARCHAR2(20));

CREATE TABLE Transactions (
  Transaction_ID      NUMBER PRIMARY KEY,
  Transaction_Date    DATE DEFAULT SYSDATE NOT NULL,
  Transaction_Type    VARCHAR2(10) NOT NULL
      CHECK (Transaction_Type IN ('WITHDRAWAL','TRANSFER','DEPOSIT')),
  Amount              NUMBER(15,2) NOT NULL CHECK (Amount > 0),
  Description         VARCHAR2(200),
  Sender_Account_ID   NUMBER NOT NULL REFERENCES Account,
  Receiver_Account_ID NUMBER REFERENCES Account,
  ECustomer_ID        NUMBER REFERENCES External_Customer,
  Card_ID             NUMBER REFERENCES Card,
  Employee_ID         NUMBER REFERENCES Employee);

CREATE SEQUENCE seq_transaction START WITH 1000;
CREATE SEQUENCE seq_payment START WITH 1000;

CREATE OR REPLACE TRIGGER trg_transaction_id
BEFORE INSERT ON Transactions FOR EACH ROW
WHEN (NEW.Transaction_ID IS NULL)
BEGIN
  :NEW.Transaction_ID := seq_transaction.NEXTVAL;
END;
/

CREATE OR REPLACE TRIGGER trg_payment_id
BEFORE INSERT ON Loan_Payment FOR EACH ROW
WHEN (NEW.Payment_ID IS NULL)
BEGIN
  :NEW.Payment_ID := seq_payment.NEXTVAL;
END;
/

SELECT table_name FROM user_tables ORDER BY table_name;