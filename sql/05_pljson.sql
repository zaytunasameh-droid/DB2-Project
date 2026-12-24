-- 05_pljson.sql

-- ===== PART A | Run as: XE_SYS =====
-- needed by PL/JSON and the PL/SQL tasks
GRANT CREATE TYPE, CREATE PROCEDURE, CREATE SYNONYM, CREATE VIEW TO homeworku;

-- ===== PART B | Run as: homeworku =====
@"D:\pljson\install.sql"

SET SERVEROUTPUT ON
DECLARE
  l_json PLJSON := PLJSON();
BEGIN
  l_json.put('message', 'Hello, JSON!');
  DBMS_OUTPUT.PUT_LINE(l_json.to_char(FALSE));
END;
/
