-- Prevent anon/authenticated roles from bypassing row-level policies with TRUNCATE.
-- Application workflows use row-level INSERT/UPDATE/DELETE only; table truncation is never required.
REVOKE TRUNCATE ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
