-- Local stand-in for the parts of Supabase that do not exist in a plain
-- Postgres. It is NOT a migration: it is never run against the real project.
--
-- It gives the migrations the three things they depend on:
--   * auth.users and auth.uid()   - the signed-in user's id
--   * storage.buckets / objects   - so the storage policies have a table
--   * storage.foldername(path)    - the folder parts of an object path
--
-- With this, the migrations and the policies can be run and tested locally,
-- which is the point: a rule that is only ever read is a rule nobody knows
-- works.

create schema if not exists auth;
create schema if not exists storage;

create table if not exists auth.users (
  id    uuid primary key default gen_random_uuid(),
  email text unique
);

-- The signed-in user, from the same setting Supabase reads the JWT into.
create or replace function auth.uid() returns uuid
language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

create table if not exists storage.buckets (
  id     text primary key,
  name   text not null,
  public boolean not null default false
);

create table if not exists storage.objects (
  id        uuid primary key default gen_random_uuid(),
  bucket_id text not null references storage.buckets (id),
  name      text not null,
  owner     uuid
);

alter table storage.objects enable row level security;

-- 'profiles/8f.../avatar.jpg' -> {'profiles','8f...'}
create or replace function storage.foldername(name text) returns text[]
language sql immutable as $$
  select (string_to_array(name, '/'))[1:array_length(string_to_array(name, '/'), 1) - 1];
$$;

-- The role Supabase runs an authenticated request as. It owns nothing, so row
-- level security applies to it.
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    create role anon nologin;
  end if;
end;
$$;

grant usage on schema public, auth, storage to authenticated, anon;

-- The tables are created after this file runs, so the grants have to be
-- defaults as well as explicit.
alter default privileges in schema public
  grant select, insert, update, delete on tables to authenticated;
alter default privileges in schema public
  grant select on tables to anon;
alter default privileges in schema public
  grant execute on functions to authenticated, anon;
alter default privileges in schema storage
  grant select, insert, update, delete on tables to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant select on all tables in schema public to anon;
grant select, insert, update, delete on storage.objects to authenticated;
grant select on storage.buckets to authenticated, anon;
grant execute on all functions in schema public, auth, storage to authenticated, anon;
