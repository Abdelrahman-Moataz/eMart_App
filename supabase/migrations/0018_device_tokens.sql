-- The addresses to send a notification to.
--
-- One row per phone, not per account: the token is what FCM knows the device
-- by, and it can change at any time (a reinstall, a restore). Signing in on the
-- same phone replaces the row, signing out removes it, and the account is what
-- the sender looks up.
create table if not exists public.device_tokens (
  token      text primary key,
  user_id    uuid not null references auth.users (id) on delete cascade,
  platform   text not null default 'android',
  updated_at timestamptz not null default now()
);

create index if not exists device_tokens_user_idx on public.device_tokens (user_id);

alter table public.device_tokens enable row level security;

-- An account can only see and change its own addresses. The sender reads the
-- table as the service role, which is not subject to this.
drop policy if exists device_tokens_own on public.device_tokens;
create policy device_tokens_own on public.device_tokens
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());
