-- 0012: an order from an account with no profile row still goes through.
--
-- `orders.order_by` is a foreign key into `profiles`. An account whose profile
-- row was never written (created in the dashboard, carried over from an older
-- build, or a sign-up that failed half way) could not place an order at all,
-- and the shopper was told "This is no longer available."
--
-- Run after the migrations, next to rls_test.sql.

begin;

insert into auth.users (id, email) values
  ('aaaaaaaa-1111-1111-1111-111111111111', 'vendor@profile-test'),
  ('bbbbbbbb-2222-2222-2222-222222222222', 'shopper@profile-test');

insert into public.vendors (id, vendor_name, email, image_url, shop_name, shop_desc)
values ('aaaaaaaa-1111-1111-1111-111111111111', 'Shop', 'vendor@profile-test', '',
        'Shop', 'profile test');

insert into public.products (id, vendor_id, p_name, p_price, p_quantity, p_imgs, p_colors)
values ('profile-test-p1', 'aaaaaaaa-1111-1111-1111-111111111111', 'Phone', '10', '5',
        array['data:image/jpeg;base64,/9j/4AAQ'], array[4294198070::bigint]);

-- The shopper deliberately has no profiles row: 0013's trigger makes one for
-- every new account, so it is removed here to stand for an account that
-- predates it.
delete from public.profiles where id = 'bbbbbbbb-2222-2222-2222-222222222222';

do $$
begin
  if exists (select 1 from public.profiles
             where id = 'bbbbbbbb-2222-2222-2222-222222222222') then
    raise exception 'setup: the shopper still has a profile';
  end if;
end $$;

set local role authenticated;
set local request.jwt.claim.sub = 'bbbbbbbb-2222-2222-2222-222222222222';

select public.place_order(
  jsonb_build_object(
    'order_code', 'PROFILE-1',
    'order_by_name', 'Nour',
    'order_by_email', 'nour@profile-test',
    'total_amount', '10'),
  jsonb_build_array(jsonb_build_object(
    'vendor_id', 'aaaaaaaa-1111-1111-1111-111111111111',
    'title', 'Phone',
    'qty', 1,
    'tPrice', '10',
    'color', 4294198070)));

reset role;

do $$
declare
  v_order   text;
  v_name    text;
  v_items   integer;
begin
  select id into v_order from public.orders where order_code = 'PROFILE-1';
  if v_order is null then
    raise exception 'no order was written for a shopper with no profile';
  end if;
  select count(*) into v_items from public.order_items where order_id = v_order;
  if v_items <> 1 then
    raise exception 'the order has % line items, expected 1', v_items;
  end if;
  select name into v_name from public.profiles
   where id = 'bbbbbbbb-2222-2222-2222-222222222222';
  if v_name is distinct from 'Nour' then
    raise exception 'the missing profile was not written from the order (got %)', v_name;
  end if;
  raise notice 'ok: an order from an account with no profile goes through';
end $$;

-- A profile that already exists is never overwritten by an order.
update public.profiles set name = 'Saved name'
 where id = 'bbbbbbbb-2222-2222-2222-222222222222';

set local role authenticated;
set local request.jwt.claim.sub = 'bbbbbbbb-2222-2222-2222-222222222222';

select public.place_order(
  jsonb_build_object('order_code', 'PROFILE-2', 'order_by_name', 'Someone else',
                     'total_amount', '10'),
  jsonb_build_array(jsonb_build_object(
    'vendor_id', 'aaaaaaaa-1111-1111-1111-111111111111',
    'title', 'Phone', 'qty', 1, 'tPrice', '10', 'color', 4294198070)));

reset role;

do $$
begin
  if (select name from public.profiles
       where id = 'bbbbbbbb-2222-2222-2222-222222222222') <> 'Saved name' then
    raise exception 'placing an order overwrote an existing profile';
  end if;
  raise notice 'ok: an existing profile is left alone';
end $$;

rollback;
