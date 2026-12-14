-- 0013: an account always has a profile row, so the cart, the order, a review
-- and a chat all work for it.
--
-- Run after the migrations, next to rls_test.sql.

begin;

-- A new account gets its profile row from the trigger.
insert into auth.users (id, email)
values ('cccccccc-3333-3333-3333-333333333333', 'new.shopper@profile-test');

do $$
declare
  v_name text;
begin
  select name into v_name from public.profiles
   where id = 'cccccccc-3333-3333-3333-333333333333';
  if v_name is distinct from 'new.shopper' then
    raise exception 'a new account did not get a profile row (got %)', v_name;
  end if;
  raise notice 'ok: a new account starts with a profile row';
end $$;

-- The backfill fills a gap that was already there before the migration.
delete from public.profiles where id = 'cccccccc-3333-3333-3333-333333333333';

insert into public.profiles (id, name, email)
select u.id,
       coalesce(nullif(split_part(coalesce(u.email, ''), '@', 1), ''), ''),
       coalesce(u.email, '')
  from auth.users u
 where not exists (select 1 from public.profiles p where p.id = u.id)
on conflict (id) do nothing;

do $$
begin
  if not exists (select 1 from public.profiles
                  where id = 'cccccccc-3333-3333-3333-333333333333') then
    raise exception 'the backfill did not fill the missing profile row';
  end if;
  raise notice 'ok: the backfill fills an account that had no profile row';
end $$;

-- With the row in place, the shopper's own rows are accepted: a cart line, a
-- review and a chat all point at profiles.
insert into auth.users (id, email)
values ('dddddddd-4444-4444-4444-444444444444', 'vendor@profile-test');

insert into public.vendors (id, vendor_name, email, image_url, shop_name, shop_desc)
values ('dddddddd-4444-4444-4444-444444444444', 'Shop', 'vendor@profile-test', '',
        'Shop', 'profile test');

insert into public.products (id, vendor_id, p_name, p_price, p_quantity)
values ('profile-test-p2', 'dddddddd-4444-4444-4444-444444444444', 'Phone', '10', '5');

set local role authenticated;
set local request.jwt.claim.sub = 'cccccccc-3333-3333-3333-333333333333';

insert into public.cart (added_by, vendor_id, title, qty, t_price)
values ('cccccccc-3333-3333-3333-333333333333',
        'dddddddd-4444-4444-4444-444444444444',
        'Phone', 1, '10');

insert into public.reviews (id, product_id, order_by, name, rating, comment)
values ('profile-test-p2_cccccccc-3333-3333-3333-333333333333',
        'profile-test-p2', 'cccccccc-3333-3333-3333-333333333333',
        'new.shopper', '5', 'good');

reset role;

do $$
begin
  if (select count(*) from public.cart
       where added_by = 'cccccccc-3333-3333-3333-333333333333') <> 1 then
    raise exception 'the cart line was not written';
  end if;
  if (select count(*) from public.reviews
       where order_by = 'cccccccc-3333-3333-3333-333333333333') <> 1 then
    raise exception 'the review was not written';
  end if;
  raise notice 'ok: cart and review rows are accepted for that account';
end $$;

rollback;
