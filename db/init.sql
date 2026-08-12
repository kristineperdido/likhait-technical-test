-- Runs once when the MySQL data volume is first created.
--
-- The table definitions used to live here as well, but they did not match the
-- Rails migrations, so db:migrate ran against tables that already existed.
-- The migrations own the schema now.
--
-- This file is still needed for the test database. The MySQL image only creates
-- expense_system_development and only grants expense_user access to it, so
-- rspec had no database it could use.

CREATE DATABASE IF NOT EXISTS expense_system_test
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

GRANT ALL PRIVILEGES ON `expense_system_test`.* TO 'expense_user'@'%';

FLUSH PRIVILEGES;
