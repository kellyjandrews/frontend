-- Ensure analytics schema exists in the _supabase database and is owned by supabase_admin
\c _supabase
create schema if not exists _analytics;
alter schema _analytics owner to supabase_admin;
\c postgres
