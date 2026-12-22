CREATE DATABASE appdb;
\c appdb

CREATE SCHEMA app;
CREATE SCHEMA hr;
CREATE TABLE app.orders  (id serial PRIMARY KEY, item text, created_at timestamptz DEFAULT now());
CREATE TABLE hr.salaries (id serial PRIMARY KEY, employee text, amount int);
INSERT INTO app.orders(item) VALUES ('demo');
INSERT INTO hr.salaries(employee, amount) VALUES ('alice', 100);

CREATE ROLE app_ro NOLOGIN;
CREATE ROLE app_rw NOLOGIN;
GRANT CONNECT ON DATABASE appdb TO app_ro, app_rw;
GRANT USAGE ON SCHEMA app TO app_ro, app_rw;
GRANT SELECT ON ALL TABLES IN SCHEMA app TO app_ro;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA app TO app_rw;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA app TO app_rw;
ALTER DEFAULT PRIVILEGES IN SCHEMA app GRANT SELECT ON TABLES TO app_ro;
ALTER DEFAULT PRIVILEGES IN SCHEMA app GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO app_rw;

CREATE ROLE vault_admin WITH LOGIN PASSWORD :'vpw' CREATEROLE;
GRANT app_ro, app_rw TO vault_admin WITH ADMIN OPTION;
GRANT pg_signal_backend TO vault_admin;

-- Owner of last resort for objects a dynamic login creates; used by revoke.sql
CREATE ROLE app_migrator NOLOGIN;
GRANT app_migrator TO vault_admin;
-- Postgres 16: lets vault_admin REASSIGN/DROP OWNED for the logins it creates
ALTER ROLE vault_admin SET createrole_self_grant = 'set, inherit';
