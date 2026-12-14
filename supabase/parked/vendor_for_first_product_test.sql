-- 0014: a shop with no vendors row can add its first product.
--
-- Run after the migrations, next to rls_test.sql.

begin;

-- A seller account that exists but has never had a vendors row.
insert into auth.users (id, email)
values ('eeeeeeee-5555-5555-5555-555555555555', 'new.shop@profile-test');

do $$
begin
  if exists (select 1 from public.vendors
              where id = 'eeeeeeee-5555-5555-5555-555555555555') then
    raise exception 'setup: the shop already has a vendors row';
  end if;
end $$;

set local role authenticated;
set local request.jwt.claim.sub = 'eeeeeeee-5555-5555-5555-555555555555';

-- The insert the seller app makes for a new product. It used to fail on
-- products_vendor_id_fkey.
insert into public.products (id, vendor_id, p_name, p_price, p_quantity, p_seller)
values ('profile-test-p3', 'eeeeeeee-5555-5555-5555-555555555555',
        'Tablet', '5000', '3', 'Nour Electronics');

reset role;

do $$
declare
  v_name  text;
  v_shop  text;
begin
  select vendor_name, shop_name into v_name, v_shop
    from public.vendors where id = 'eeeeeeee-5555-5555-5555-555555555555';
  if v_name is distinct from 'Nour Electronics' then
    raise exception 'the vendors row was not made from the product (name %)', v_name;
  end if;
  if v_shop is distinct from 'Nour Electronics' then
    raise exception 'the shop name was not carried over (shop %)', v_shop;
  end if;
  if not exists (select 1 from public.products where id = 'profile-test-p3') then
    raise exception 'the product was not written';
  end if;
  raise notice 'ok: the first product of a shop with no vendors row goes through';
end $$;

-- A shop that already has its row keeps the name it chose.
update public.vendors set vendor_name = 'Chosen name', shop_name = 'Chosen shop'
 where id = 'eeeeeeee-5555-5555-5555-555555555555';

set local role authenticated;
set local request.jwt.claim.sub = 'eeeeeeee-5555-5555-5555-555555555555';

insert into public.products (id, vendor_id, p_name, p_price, p_quantity, p_seller)
values ('profile-test-p4', 'eeeeeeee-5555-5555-5555-555555555555',
        'Cable', '50', '9', 'Something else');

reset role;

do $$
begin
  if (select vendor_name from public.vendors
       where id = 'eeeeeeee-5555-5555-5555-555555555555') <> 'Chosen name' then
    raise exception 'an existing vendors row was overwritten by a product insert';
  end if;
  raise notice 'ok: an existing vendors row is left alone';
end $$;

rollback;
