-- The rules, proved. Each block is one sentence from firestore.rules, written
-- as a query that must succeed and a query that must be refused.
--
-- Run with supabase/tests/run-local.sh. Every "must be refused" is a
-- savepoint, so one refusal does not stop the rest of the file.

\set ON_ERROR_STOP on
\set QUIET on

-- One transaction for the whole file: savepoints need it, and rolling back at
-- the end leaves nothing behind, so the file can be run again as it is.
begin;

-- ---------------------------------------------------------------- fixtures --
-- Three people: a shop, a shopper, and a stranger with no part in anything.
insert into auth.users (id, email) values
  ('11111111-1111-1111-1111-111111111111', 'seller@shopdemo.app'),
  ('22222222-2222-2222-2222-222222222222', 'buyer@shopdemo.app'),
  ('33333333-3333-3333-3333-333333333333', 'stranger@example.com')
on conflict do nothing;

insert into public.vendors (id, vendor_name, email, shop_name)
values ('11111111-1111-1111-1111-111111111111', 'Demo shop', 'seller@shopdemo.app', 'Demo shop')
on conflict do nothing;

insert into public.profiles (id, name, email)
values ('22222222-2222-2222-2222-222222222222', 'Nour', 'buyer@shopdemo.app'),
       ('33333333-3333-3333-3333-333333333333', 'Stranger', 'stranger@example.com')
on conflict do nothing;

insert into public.products (id, vendor_id, p_name, p_price, p_quantity, p_wishlist)
values ('PROD0000000000000001', '11111111-1111-1111-1111-111111111111',
        'Wireless earbuds', '1299', '5', '{}')
on conflict do nothing;

insert into public.orders (id, order_code, order_by, order_by_name, total_amount, order_date)
values ('ORDER000000000000001', 'EM-261213-1234', '22222222-2222-2222-2222-222222222222',
        'Nour', '3897', now())
on conflict do nothing;

insert into public.order_items (id, order_id, vendor_id, order_by, position, title, qty, t_price)
values ('ITEM0000000000000001', 'ORDER000000000000001',
        '11111111-1111-1111-1111-111111111111',
        '22222222-2222-2222-2222-222222222222', 0, 'Wireless earbuds', 3, '1299')
on conflict do nothing;

insert into public.reviews (id, product_id, vendor_id, order_by, name, rating, comment)
values ('PROD0000000000000001_22222222-2222-2222-2222-222222222222',
        'PROD0000000000000001', '11111111-1111-1111-1111-111111111111',
        '22222222-2222-2222-2222-222222222222', 'Nour', 4, 'good')
on conflict do nothing;

insert into public.chats (id, from_id, to_id, friend_name, sender_name, users)
values ('22222222-2222-2222-2222-222222222222_11111111-1111-1111-1111-111111111111',
        '22222222-2222-2222-2222-222222222222',
        '11111111-1111-1111-1111-111111111111',
        'Demo shop', 'Nour', '{}')
on conflict do nothing;

\echo '== as the shop: orders and products'
set local role authenticated;
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';

do $$
declare n int;
begin
  select count(*) into n from public.orders;
  if n <> 1 then raise exception 'the shop must see the order it sells into, saw %', n; end if;
end $$;

-- The vendor moves the order forward: allowed, and only those fields.
update public.orders set order_confirmed = true where id = 'ORDER000000000000001';

-- The vendor tries to rewrite the order code: refused by orders_guard_update.
savepoint s1;
do $$
begin
  update public.orders set order_code = 'HACKED' where id = 'ORDER000000000000001';
  raise exception 'FAIL: a vendor rewrote the order code';
exception when insufficient_privilege then
  raise notice 'ok: a vendor cannot rewrite the order code';
end $$;
rollback to savepoint s1;

-- The vendor sees their own line items, and no other shop's.
do $$
declare n int;
begin
  select count(*) into n from public.order_items;
  if n <> 1 then raise exception 'the shop must see one line item, saw %', n; end if;
end $$;

-- The vendor reads one profile row, their own: profiles are self-only.
do $$
declare n int; own int;
begin
  select count(*) into n from public.profiles;
  select count(*) into own from public.profiles
   where id = '11111111-1111-1111-1111-111111111111';
  if n <> 1 or own <> 1 then
    raise exception 'a vendor must see only their own profile, saw % rows (% own)', n, own;
  end if;
end $$;

\echo '== as the shopper: their own order, their own profile'
reset role;
set local role authenticated;
set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';

do $$
declare n int;
begin
  select count(*) into n from public.orders;
  if n <> 1 then raise exception 'the shopper must see their own order, saw %', n; end if;
  select count(*) into n from public.profiles;
  if n <> 1 then raise exception 'the shopper must see their own profile, saw %', n; end if;
end $$;

-- A shopper cannot move an order. Note the difference from Firestore: there
-- the write failed loudly (permission-denied); here the row is invisible to
-- the policy, so the UPDATE matches nothing and changes nothing. The app has
-- to look at how many rows came back, which is why this check counts them.
savepoint s2;
do $$
declare touched int;
begin
  update public.orders set order_confirmed = true where id = 'ORDER000000000000001';
  get diagnostics touched = row_count;
  if touched <> 0 then
    raise exception 'FAIL: a shopper moved an order (% rows)', touched;
  end if;
  raise notice 'ok: a shopper cannot move an order (0 rows touched)';
end $$;
rollback to savepoint s2;

-- A shopper may change only p_wishlist on a product.
update public.products set p_wishlist = array['22222222-2222-2222-2222-222222222222']
 where id = 'PROD0000000000000001';

savepoint s3;
do $$
begin
  update public.products set p_name = 'HACKED' where id = 'PROD0000000000000001';
  raise exception 'FAIL: a shopper renamed a product';
exception when insufficient_privilege then
  raise notice 'ok: a shopper cannot rename a product';
end $$;
rollback to savepoint s3;

-- A review whose id does not match product_id + '_' + uid is refused.
savepoint s4;
do $$
begin
  insert into public.reviews (id, product_id, order_by, rating, comment)
  values ('not-the-right-id', 'PROD0000000000000001',
          '22222222-2222-2222-2222-222222222222', 5, 'sneaky');
  raise exception 'FAIL: a review with a made-up id was accepted';
exception when insufficient_privilege then
  raise notice 'ok: a review id must be product_id_uid';
end $$;
rollback to savepoint s4;

-- A shopper may change the stars, not the product the review is about.
update public.reviews set rating = 5
 where id = 'PROD0000000000000001_22222222-2222-2222-2222-222222222222';

savepoint s5;
do $$
begin
  update public.reviews set product_id = 'SOMEONE-ELSES'
   where id = 'PROD0000000000000001_22222222-2222-2222-2222-222222222222';
  raise exception 'FAIL: a review was moved to another product';
exception when insufficient_privilege then
  raise notice 'ok: a review cannot be moved to another product';
end $$;
rollback to savepoint s5;

-- The chat: a message lands and the conversation's preview follows it.
insert into public.messages (id, chat_id, uid, msg)
values ('MSG00000000000000001',
        '22222222-2222-2222-2222-222222222222_11111111-1111-1111-1111-111111111111',
        '22222222-2222-2222-2222-222222222222', 'هل الطلب في الطريق؟');

do $$
declare preview text;
begin
  select last_msg into preview from public.chats
   where id = '22222222-2222-2222-2222-222222222222_11111111-1111-1111-1111-111111111111';
  if preview <> 'هل الطلب في الطريق؟' then
    raise exception 'the chat preview did not follow the message: %', preview;
  end if;
  raise notice 'ok: the conversation preview follows the message';
end $$;

\echo '== as the stranger: nothing'
reset role;
set local role authenticated;
set local request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';

do $$
declare o int; p int; r int; c int; m int;
begin
  select count(*) into o from public.orders;
  select count(*) into p from public.profiles;
  select count(*) into c from public.chats;
  select count(*) into m from public.messages;
  -- The catalogue and the reviews are public, as they were in Firestore.
  select count(*) into r from public.reviews;
  -- The stranger has a profile of their own (the fixture made one); what
  -- matters is that it is the only one they can see.
  if p <> 1 then
    raise exception 'a stranger must see only their own profile, saw %', p;
  end if;
  if o <> 0 or c <> 0 or m <> 0 then
    raise exception 'a stranger saw private rows: orders %, chats %, messages %', o, c, m;
  end if;
  if r < 1 then raise exception 'the reviews must stay public'; end if;
  raise notice 'ok: a stranger sees the catalogue and nothing else';
end $$;

-- The stranger cannot put a product in someone else's shop.
savepoint s6;
do $$
begin
  insert into public.products (id, vendor_id, p_name, p_price)
  values ('PROD0000000000000002', '11111111-1111-1111-1111-111111111111', 'Not mine', '1');
  raise exception 'FAIL: a stranger created a product in another shop';
exception when insufficient_privilege or foreign_key_violation then
  raise notice 'ok: a stranger cannot create a product in another shop';
end $$;
rollback to savepoint s6;

-- Under their own id they open a shop of their own: 0014 writes the vendors
-- row, so a new shop's first product is not refused for want of one.
savepoint s7;
do $$
begin
  insert into public.products (id, vendor_id, p_name, p_price)
  values ('PROD0000000000000003', '33333333-3333-3333-3333-333333333333', 'Mine', '1');
  if not exists (select 1 from public.vendors
                  where id = '33333333-3333-3333-3333-333333333333') then
    raise exception 'FAIL: the product was written with no vendors row';
  end if;
  raise notice 'ok: an account that lists a product opens a shop of its own';
end $$;
rollback to savepoint s7;

\echo '== the order view still looks like a Firestore order'
reset role;
set local role authenticated;
set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
do $$
declare v_items jsonb; v_vendors text[];
begin
  select orders, vendors into v_items, v_vendors from public.orders_with_items
   where id = 'ORDER000000000000001';
  if jsonb_array_length(v_items) <> 1 then
    raise exception 'the order view lost its line items: %', v_items;
  end if;
  if not ('11111111-1111-1111-1111-111111111111' = any (v_vendors)) then
    raise exception 'the order view lost its vendors: %', v_vendors;
  end if;
  raise notice 'ok: orders_with_items rebuilds orders[] and vendors[]';
end $$;

-- ---- the two multi-row writes ------------------------------------------
reset role;
set local role authenticated;
set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
do $$
declare v_id text; v_n integer; v_vendors integer;
begin
  v_id := public.place_order(
    jsonb_build_object('order_code', 'ORD-1', 'order_by_name', 'nour',
                       'payment_method', 'Cash on Delivery', 'total_amount', '120'),
    jsonb_build_array(
      jsonb_build_object('vendor_id', '11111111-1111-1111-1111-111111111111',
                         'title', 'shirt', 'qty', 2, 'tPrice', '60')));
  if v_id is null then raise exception 'place_order returned no id'; end if;
  select count(*) into v_n from public.order_items where order_id = v_id;
  if v_n <> 1 then raise exception 'place_order wrote % line items, expected 1', v_n; end if;
  if not exists (select 1 from public.orders where id = v_id and order_by = auth.uid()) then
    raise exception 'place_order did not attribute the order to the shopper';
  end if;
  raise notice 'ok: place_order writes the order and its line items together';
end $$;

-- a vendor sees that order; the shopper sees it as their own
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
do $$
declare v_n integer;
begin
  select count(*) into v_n from public.my_vendor_orders;
  if v_n < 1 then raise exception 'the vendor cannot see an order containing their product'; end if;
  raise notice 'ok: my_vendor_orders shows the vendor their order';
end $$;

-- ---- open a conversation twice: one row, both members --------------------
set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
do $$
declare a text; b text; v_chats integer; v_members integer;
begin
  a := public.open_chat('11111111-1111-1111-1111-111111111111', 'shop', 'nour');
  b := public.open_chat('11111111-1111-1111-1111-111111111111', 'shop', 'nour');
  if a <> b then raise exception 'open_chat made two ids: % and %', a, b; end if;
  select count(*) into v_chats from public.chats where id = a;
  if v_chats <> 1 then raise exception 'open_chat made % conversations', v_chats; end if;
  select count(*) into v_members from public.chat_members where chat_id = a;
  if v_members <> 2 then raise exception 'chat % has % members, expected 2', a, v_members; end if;
  raise notice 'ok: open_chat is idempotent and adds both members';
end $$;

-- ---- a return is the shop's to declare -----------------------------------
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
do $$
declare v_n integer;
begin
  with touched as (
    update public.orders set order_returned = true
     where id = 'ORDER000000000000001'
     returning 1
  )
  select count(*) into v_n from touched;
  if v_n <> 1 then
    raise exception 'the vendor could not mark an order returned (% rows)', v_n;
  end if;
  raise notice 'ok: the shop may mark an order returned';
end $$;

set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
do $$
declare v_n integer;
begin
  with touched as (
    update public.orders set order_returned = false
     where id = 'ORDER000000000000001'
     returning 1
  )
  select count(*) into v_n from touched;
  if v_n <> 0 then
    raise exception 'a shopper marked an order returned (% rows)', v_n;
  end if;
  raise notice 'ok: a shopper cannot declare a return (0 rows touched)';
end $$;

rollback;

\echo 'ALL POLICY CHECKS PASSED'
