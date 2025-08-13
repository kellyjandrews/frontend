-- Create a simple sample_items table and seed data for demo
create table if not exists public.sample_items (
	id bigserial primary key,
	name text not null,
	description text
);

-- Allow anon (public) read access via PostgREST
alter table public.sample_items enable row level security;
do $$
begin
	if not exists (
		select 1 from pg_policies where schemaname = 'public' and tablename = 'sample_items' and policyname = 'Allow read to anon'
	) then
		create policy "Allow read to anon"
		on public.sample_items for select
		to anon
		using (true);
	end if;
end$$;

insert into public.sample_items (name, description)
values
	('First item', 'Hello from Supabase'),
	('Second item', 'Rendered by Next.js'),
	('Third item', 'Served through Kong');


