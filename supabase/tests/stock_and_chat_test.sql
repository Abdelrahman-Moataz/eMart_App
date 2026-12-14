-- 0015 and 0016: a shop can start a conversation, and an order moves stock.
--
-- Run after the migrations, next to rls_test.sql.

begin;

insert into auth.users (id, email) values
  ('a0000000-1111-1111-1111-111111111111', 'shop@stock-test'),
  ('b0000000-2222-2222-2222-222222222222', 'shopper@stock-test');

insert into public.vendors (id, vendor_name, email, image_url, shop_name, shop_desc)
values ('a0000000-1111-1111-1111-111111111111', 'Shop', 'shop@stock-test', '', 'Shop', 'stock test');

insert into public.products (id, vendor_id, p_name, p_price, p_quantity, p_colors)
values ('stock-test-p1', 'a0000000-1111-1111-1111-111111111111', 'Five left', '10', '5',
        array[4294198070::bigint]);

-- 0015: the shop opens the conversation, the shopper is the other side.
set local role authenticated;
set local request.jwt.claim.sub = 'a0000000-1111-1111-1111-111111111111';

select public.open_chat(
  'b0000000-2222-2222-2222-222222222222', 'Shopper', 'Shop') as chat_from_shop \gset

reset role;

do $$
begin
  if not exists (select 1 from public.chats
                  where from_id = 'a0000000-1111-1111-1111-111111111111'
                    and to_id = 'b0000000-2222-2222-2222-222222222222') then
    raise exception 'a shop could not open a conversation with a shopper';
  end if;
  raise notice 'ok: a shop starts a conversation with a shopper';
end $$;

set local role authenticated;
set local request.jwt.claim.sub = 'b0000000-2222-2222-2222-222222222222';

do $$
declare n int;
begin
  select count(*) into n from public.chats;
  if n <> 1 then
    raise exception 'the shopper sees % conversations, expected 1', n;
  end if;
  raise notice 'ok: the shopper sees the conversation the shop started';
end $$;

-- 0016: an order takes the stock.
do $$
declare v_id text;
begin
  v_id := public.place_order(
    jsonb_build_object('order_code', 'STOCK-1', 'order_by_name', 'Shopper', 'total_amount', '20'),
    jsonb_build_array(jsonb_build_object(
      'product_id', 'stock-test-p1', 'vendor_id', 'a0000000-1111-1111-1111-111111111111',
      'title', 'Five left', 'qty', 2, 'tPrice', '20', 'color', 4294198070)));
  raise notice 'order % placed', v_id;
end $$;

reset role;

do $$
declare q text;
begin
  select p_quantity into q from public.products where id = 'stock-test-p1';
  if q <> '3' then
    raise exception 'stock after a two item order is %, expected 3', q;
  end if;
  raise notice 'ok: two items took the stock from 5 to 3';
end $$;

-- More than there is: the order is refused whole and nothing is written.
set local role authenticated;
set local request.jwt.claim.sub = 'b0000000-2222-2222-2222-222222222222';

do $$
declare v_id text;
begin
  begin
    v_id := public.place_order(
      jsonb_build_object('order_code', 'STOCK-2', 'order_by_name', 'Shopper', 'total_amount', '50'),
      jsonb_build_array(jsonb_build_object(
        'product_id', 'stock-test-p1', 'vendor_id', 'a0000000-1111-1111-1111-111111111111',
        'title', 'Five left', 'qty', 10, 'tPrice', '50', 'color', 4294198070)));
    raise exception 'FAIL: an order for more than the stock went through';
  exception when sqlstate '22023' then
    raise notice 'ok: an order for more than the stock is refused';
  end;
end $$;

reset role;

do $$
declare q text; n int;
begin
  select p_quantity into q from public.products where id = 'stock-test-p1';
  select count(*) into n from public.orders where order_code = 'STOCK-2';
  if q <> '3' then
    raise exception 'the refused order still moved the stock to %', q;
  end if;
  if n <> 0 then
    raise exception 'the refused order left % order rows behind', n;
  end if;
  raise notice 'ok: a refused order leaves the stock and the order table untouched';
end $$;

-- A returned order puts the stock back.
set local role authenticated;
set local request.jwt.claim.sub = 'a0000000-1111-1111-1111-111111111111';

update public.orders set order_returned = true where order_code = 'STOCK-1';

reset role;

do $$
declare q text;
begin
  select p_quantity into q from public.products where id = 'stock-test-p1';
  if q <> '5' then
    raise exception 'stock after the return is %, expected 5', q;
  end if;
  raise notice 'ok: a returned order puts the stock back';
end $$;

-- A line from an older cart carries no product and takes nothing.
set local role authenticated;
set local request.jwt.claim.sub = 'b0000000-2222-2222-2222-222222222222';

select public.place_order(
  jsonb_build_object('order_code', 'STOCK-3', 'order_by_name', 'Shopper', 'total_amount', '10'),
  jsonb_build_array(jsonb_build_object(
    'vendor_id', 'a0000000-1111-1111-1111-111111111111',
    'title', 'Five left', 'qty', 1, 'tPrice', '10', 'color', 4294198070)));

reset role;

do $$
declare q text;
begin
  select p_quantity into q from public.products where id = 'stock-test-p1';
  if q <> '5' then
    raise exception 'a line with no product_id moved the stock to %', q;
  end if;
  raise notice 'ok: a line with no product_id leaves the stock alone';
end $$;

rollback;
