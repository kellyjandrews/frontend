-- Ensure realtime schema exists and is owned by supabase_admin
create schema if not exists _realtime;
alter schema _realtime owner to supabase_admin;
