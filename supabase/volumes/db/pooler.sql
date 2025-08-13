-- Ensure pooler support schema exists and is owned by supabase_admin
\c _supabase
create schema if not exists _supavisor;
alter schema _supavisor owner to supabase_admin;
\c postgres
