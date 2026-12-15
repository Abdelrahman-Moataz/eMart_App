-- 0020: delivery is priced by governorate, by the database.
--
-- Run after the migrations, next to the other tests. Everything happens inside
-- one transaction that is rolled back at the end.

begin;

insert into auth.users (id, email) values
  ('c0000000-1111-1111-1111-111111111111', 'shop@delivery-test'),
  ('d0000000-2222-2222-2222-222222222222', 'shopper@delivery-test');

insert into public.vendors (id, vendor_name, email, image_url, shop_name, shop_desc)
values ('c0000000-1111-1111-1111-111111111111', 'Shop', 'shop@delivery-test', '', 'Shop', 'delivery test');

insert into public.products (id, vendor_id, p_name, p_price, p_quantity, p_colors)
values ('delivery-p1', 'c0000000-1111-1111-1111-111111111111', 'Item', '100', '10',
        array[4294198070::bigint]);

-- All 27 governorates, each with a price and a delivery time.
do $$
declare
  n integer;
begin
  select count(*) into n from public.delivery_zones;
  if n <> 27 then
    raise exception 'expected 27 governorates, found %', n;
  end if;
  if exists (select 1 from public.delivery_zones where fee <= 0) then
    raise exception 'a governorate has no delivery price';
  end if;
  raise notice 'ok: 27 governorates, each priced';
end $$;

-- The quote the app asks for before ordering.
do $$
declare
  q jsonb := public.delivery_quote('alexandria');
begin
  if (q->>'fee')::numeric <> 55 then
    raise exception 'Alexandria quoted %', q->>'fee';
  end if;
  raise notice 'ok: Alexandria quotes 55';
end $$;

-- The order is priced by the database: 2 x 100 items plus 55 delivery.
set local role authenticated;
set local request.jwt.claim.sub = 'd0000000-2222-2222-2222-222222222222';

select public.place_order(
  jsonb_build_object(
    'order_by_name', 'Shopper',
    'order_by_email', 'shopper@delivery-test',
    'payment_method', 'Cash on Delivery',
    'delivery_governorate', 'alexandria',
    'total_amount', '1'),                    -- a lie the database must ignore
  jsonb_build_array(jsonb_build_object(
    'vendor_id', 'c0000000-1111-1111-1111-111111111111',
    'title', 'Item', 'qty', 2, 'tPrice', '100',
    'product_id', 'delivery-p1'))
) as order_id \gset

reset role;

do $$
declare
  o record;
begin
  select subtotal, delivery_fee, total_amount, delivery_governorate
    into o
    from public.orders
   where order_by = 'd0000000-2222-2222-2222-222222222222'
   order by created_at desc
   limit 1;
  if o.subtotal <> 200 then
    raise exception 'subtotal is %, expected 200', o.subtotal;
  end if;
  if o.delivery_fee <> 55 then
    raise exception 'delivery fee is %, expected 55', o.delivery_fee;
  end if;
  if o.total_amount <> '255' then
    raise exception 'total is %, expected 255 (the client total was ignored)', o.total_amount;
  end if;
  if o.delivery_governorate <> 'alexandria' then
    raise exception 'governorate is %', o.delivery_governorate;
  end if;
  raise notice 'ok: 200 + 55 = 255, and the client-supplied total was ignored';
end $$;

-- A governorate nobody delivers to is refused, not silently free.
set local role authenticated;
set local request.jwt.claim.sub = 'd0000000-2222-2222-2222-222222222222';
do $$
begin
  begin
    perform public.place_order(
      jsonb_build_object('delivery_governorate', 'atlantis'),
      jsonb_build_array(jsonb_build_object(
        'vendor_id', 'c0000000-1111-1111-1111-111111111111',
        'title', 'Item', 'qty', 1, 'tPrice', '100')));
    raise exception 'an order to a place nobody delivers to was accepted';
  exception when sqlstate '22023' then
    raise notice 'ok: an unknown governorate is refused';
  end;
end $$;
reset role;

-- The shop can change a price; the shopper cannot.
set local role authenticated;
set local request.jwt.claim.sub = 'c0000000-1111-1111-1111-111111111111';
update public.delivery_zones set fee = 65 where code = 'alexandria';
reset role;

do $$
begin
  if (select fee from public.delivery_zones where code = 'alexandria') <> 65 then
    raise exception 'the shop could not change a delivery price';
  end if;
  raise notice 'ok: the shop sets its own delivery price';
end $$;

set local role authenticated;
set local request.jwt.claim.sub = 'd0000000-2222-2222-2222-222222222222';
do $$
declare
  changed integer;
begin
  update public.delivery_zones set fee = 1 where code = 'alexandria';
  get diagnostics changed = row_count;
  if changed <> 0 then
    raise exception 'a shopper changed a delivery price';
  end if;
  raise notice 'ok: a shopper cannot change delivery prices';
end $$;
reset role;

rollback;
