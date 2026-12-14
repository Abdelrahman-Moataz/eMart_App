-- An order takes the stock off the product, in the database.
--
-- Stock lived only in the seller's hands: an order never moved it, so a shop
-- could sell the same last unit any number of times. Nothing in the schema
-- even said which product a line came from: neither cart nor order_items had a
-- product_id.
--
-- This adds the link and moves the stock in a trigger, so it happens for every
-- insert whatever writes it. A line whose quantity is more than the stock is
-- refused and the whole order rolls back with it, so a shop never ships a
-- partial order it did not agree to. The product row is locked while the stock
-- is read and written, so two shoppers ordering the last unit cannot both win.
--
-- A returned order puts the stock back (the shop marks it returned, 0009).
-- Un-returning it does not take the stock again: by then it may have been sold,
-- and a shop can adjust the count itself.
--
-- Idempotent: columns with if not exists, functions and triggers replaced.

alter table public.cart
  add column if not exists product_id text references public.products (id) on delete cascade;

alter table public.order_items
  add column if not exists product_id text references public.products (id) on delete set null;

-- ------------------------------------------------------------------ taking --
create or replace function public.order_items_take_stock() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_stock integer;
  v_left  integer;
begin
  -- A line from a cart written before this change has no product to take from.
  if new.product_id is null then
    return new;
  end if;

  select stock_value into v_stock
    from public.products where id = new.product_id
   for update;

  if not found then
    return new;
  end if;

  v_left := coalesce(v_stock, 0) - coalesce(new.qty, 0);
  if v_left < 0 then
    raise exception 'only % left of %', coalesce(v_stock, 0), new.title
      using errcode = '22023';
  end if;

  update public.products set p_quantity = v_left::text where id = new.product_id;
  return new;
end;
$$;

drop trigger if exists order_items_take_stock on public.order_items;
create trigger order_items_take_stock
  before insert on public.order_items
  for each row execute function public.order_items_take_stock();

-- ---------------------------------------------------------------- returning --
create or replace function public.orders_restore_stock() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  r record;
begin
  if new.order_returned and not coalesce(old.order_returned, false) then
    for r in select product_id, qty from public.order_items
              where order_id = new.id and product_id is not null loop
      update public.products
         set p_quantity = (coalesce(stock_value, 0) + coalesce(r.qty, 0))::text
       where id = r.product_id;
    end loop;
  end if;
  return new;
end;
$$;

drop trigger if exists orders_restore_stock on public.orders;
create trigger orders_restore_stock
  after update on public.orders
  for each row execute function public.orders_restore_stock();

-- The field guard refuses a shopper's change to anything but p_wishlist, and
-- the stock trigger is such a change: an order written by the shopper moves
-- p_quantity on the shop's product. An update issued from inside another
-- trigger is therefore allowed to change that one column and nothing else.
-- pg_trigger_depth() cannot be set by a client; it is the database's own depth.
create or replace function public.products_guard_update() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  changed text[];
begin
  if auth.uid() is null then
    return new;
  end if;

  if pg_trigger_depth() >= 2
     and (to_jsonb(new) - 'p_quantity' - 'stock_value' - 'price_value')
       = (to_jsonb(old) - 'p_quantity' - 'stock_value' - 'price_value') then
    return new;                          -- the stock trigger, moving the count
  end if;

  if new.vendor_id is not distinct from auth.uid() then
    return new;                                   -- the owner: anything goes
  end if;

  select array_agg(key) into changed
  from jsonb_each(to_jsonb(new)) n
  where n.value is distinct from (to_jsonb(old) -> n.key);

  if changed is not null then
    changed := array(
      select k from unnest(changed) k
      where k not in ('price_value', 'stock_value', 'created_at'));
  end if;

  if changed is not null and array_length(changed, 1) > 0
     and not (changed <@ array['p_wishlist']) then
    raise exception 'a shopper may only change p_wishlist on this product, not %',
      array_to_string(changed, ', ')
      using errcode = '42501';
  end if;
  return new;
end;
$$;

-- place_order now carries the product each line came from, which is what the
-- stock trigger reads. The rest of the function is unchanged from 0012.
create or replace function public.place_order(p_order jsonb, p_items jsonb)
returns text
language plpgsql security invoker set search_path = public as $$
declare
  v_id    text := public.doc_id();
  v_me    uuid := auth.uid();
  v_item  jsonb;
  v_pos   integer := 0;
begin
  if v_me is null then
    raise exception 'sign in to place an order' using errcode = '42501';
  end if;
  if p_items is null or jsonb_array_length(p_items) = 0 then
    raise exception 'an order needs at least one item' using errcode = '22023';
  end if;

  insert into public.profiles (id, name, email)
  values (
    v_me,
    coalesce(p_order->>'order_by_name', ''),
    coalesce(p_order->>'order_by_email', ''))
  on conflict (id) do nothing;

  insert into public.orders (
    id, order_code, order_date, order_by, order_by_name, order_by_email,
    order_by_address, order_by_state, order_by_city, order_by_phone,
    order_by_postalcode, shipping_method, payment_method, payment_status,
    order_placed, total_amount)
  values (
    v_id,
    coalesce(p_order->>'order_code', ''),
    coalesce((p_order->>'order_date')::timestamptz, now()),
    v_me,
    coalesce(p_order->>'order_by_name', ''),
    coalesce(p_order->>'order_by_email', ''),
    coalesce(p_order->>'order_by_address', ''),
    coalesce(p_order->>'order_by_state', ''),
    coalesce(p_order->>'order_by_city', ''),
    coalesce(p_order->>'order_by_phone', ''),
    coalesce(p_order->>'order_by_postalcode', ''),
    coalesce(p_order->>'shipping_method', 'Home Delivery'),
    coalesce(p_order->>'payment_method', ''),
    'unpaid',
    true,
    coalesce(p_order->>'total_amount', ''));

  for v_item in select * from jsonb_array_elements(p_items) loop
    insert into public.order_items (
      id, order_id, vendor_id, order_by, position, title, img, color, qty, t_price,
      product_id)
    values (
      public.doc_id(),
      v_id,
      (v_item->>'vendor_id')::uuid,
      v_me,
      v_pos,
      coalesce(v_item->>'title', ''),
      coalesce(v_item->>'img', ''),
      nullif(v_item->>'color', '')::bigint,
      coalesce(nullif(v_item->>'qty', '')::integer, 1),
      coalesce(v_item->>'tPrice', v_item->>'t_price', ''),
      nullif(v_item->>'product_id', ''));
    v_pos := v_pos + 1;
  end loop;

  return v_id;
end;
$$;
