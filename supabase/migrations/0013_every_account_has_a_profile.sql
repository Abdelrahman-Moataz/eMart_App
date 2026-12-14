-- Every account has a profile row, so nothing a shopper does depends on a row
-- that was never written.
--
-- profiles is the anchor for a shopper's own rows: cart.added_by,
-- orders.order_by, order_items.order_by, reviews.order_by and chats.from_id
-- all point at it. An account with no profile row therefore fails at the first
-- thing it tries - adding to the cart, placing the order, leaving a review,
-- opening a chat with a shop - with a foreign key violation, which the app
-- reports as "This is no longer available." 0012 covered the order; this
-- covers the rest, and stops new gaps appearing at all.
--
-- Idempotent: the backfill only inserts what is missing, and the trigger is
-- dropped and recreated.

-- 1. Fill the gaps that already exist, taking the name from the address.
insert into public.profiles (id, name, email)
select u.id,
       coalesce(nullif(split_part(coalesce(u.email, ''), '@', 1), ''), ''),
       coalesce(u.email, '')
  from auth.users u
 where not exists (select 1 from public.profiles p where p.id = u.id)
on conflict (id) do nothing;

-- 2. Every account made from now on starts with a profile row.
--
-- Security definer because the account is created by the auth service's own
-- role, which has no rights on public.profiles; the row is written as the
-- owner of the function instead. An account that already has a row (the app
-- writes one at sign-up) is left exactly as the app wrote it.
create or replace function public.profile_for_new_account() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name, email)
  values (new.id,
          coalesce(nullif(split_part(coalesce(new.email, ''), '@', 1), ''), ''),
          coalesce(new.email, ''))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists profile_for_new_account on auth.users;
create trigger profile_for_new_account
  after insert on auth.users
  for each row execute function public.profile_for_new_account();
