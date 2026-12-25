-- 02_users_roles.sql

-- ===== PART A   |   Run as: XE_SYS =====
-- 6) User
CREATE USER homeworku IDENTIFIED BY homework123
  DEFAULT TABLESPACE homeworkts
  QUOTA 100M ON homeworkts
  PROFILE homeworkpf;

GRANT CREATE SESSION, CREATE TABLE TO homeworku;

-- 7) Another account that owns a table
CREATE USER hwother IDENTIFIED BY other123
  DEFAULT TABLESPACE users QUOTA 10M ON users;

CREATE TABLE hwother.demo_items (
  id   NUMBER PRIMARY KEY,
  name VARCHAR2(50));

INSERT INTO hwother.demo_items VALUES (1, 'First');
COMMIT;

CREATE ROLE homeworkrole;
GRANT CREATE SESSION, CREATE ANY INDEX TO homeworkrole;
GRANT SELECT, INSERT, UPDATE, DELETE ON hwother.demo_items TO homeworkrole;
GRANT homeworkrole TO homeworku;

-- ===== PART B   |   Run as: homeworku =====
SELECT * FROM session_roles;
SELECT * FROM session_privs;

SELECT * FROM hwother.demo_items;
INSERT INTO hwother.demo_items VALUES (2, 'Second');
UPDATE hwother.demo_items SET name = 'Updated' WHERE id = 2;
DELETE FROM hwother.demo_items WHERE id = 2;
COMMIT;

CREATE INDEX demo_name_idx ON hwother.demo_items(name);
SELECT index_name, table_owner, table_name FROM user_indexes;

-- negative test: must fail with ORA-01031
CREATE VIEW test_v AS SELECT * FROM dual;

SELECT * FROM role_sys_privs WHERE role = 'HOMEWORKROLE';
SELECT * FROM role_tab_privs WHERE role = 'HOMEWORKROLE';