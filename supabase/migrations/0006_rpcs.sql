-- The two writes the apps used to do as more than one Firestore write, done
-- here as one statement each.
--
-- Firestore had no transactions in this app: it wrote the order document and
-- its line items in a single document (the items were an array field), and it
-- opened a conversation with one `set(merge: true)`. Postgres splits both
-- across rows, so these functions put them back into one atomic call. They run
-- with the caller's permissions (`security invoker`), so every policy and
-- trigger still applies exactly as it does to a plain insert.

-- ------------------------------------------------------------- place order --
-- p_order is the order without its line items:
--   {order_code, order_by_name, order_by_email, order_by_address, order_by_state,
--    order_by_city, order_by_phone, order_by_postalcode, shipping_method,
--    payment_method, total_amount}
-- p_items is the line items the cart held:
--   [{vendor_id, title, img, color, qty, tPrice}]
--
-- Returns the new order id. If any line item fails its policy, nothing is
-- written: the whole call rolls back.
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
      id, order_id, vendor_id, order_by, position, title, img, color, qty, t_price)
    values (
      public.doc_id(),
      v_id,
      (v_item->>'vendor_id')::uuid,
      v_me,
      v_pos,
      coalesce(v_item->>'title', ''),
      coalesce(v_item->>'img', ''),
      nullif(v_item->>'color', '')::integer,
      coalesce(nullif(v_item->>'qty', '')::integer, 1),
      coalesce(v_item->>'tPrice', v_item->>'t_price', ''));
    v_pos := v_pos + 1;
  end loop;

  return v_id;
end;
$$;

-- --------------------------------------------------------------- open chat --
-- One conversation per pair, under an id both sides can compute: the two user
-- ids in a fixed order. This is the id the shopper's app already derives, and
-- it is why opening the same conversation twice cannot make a second one.
--
-- p_vendor must be the other party's user id (a vendors row). The trigger on
-- chats adds both people to chat_members.
create or replace function public.open_chat(
  p_friend uuid, p_friend_name text default '', p_sender_name text default '')
returns text
language plpgsql security invoker set search_path = public as $$
declare
  v_me uuid := auth.uid();
  v_id text;
begin
  if v_me is null then
    raise exception 'sign in to open a conversation' using errcode = '42501';
  end if;
  if p_friend is null then
    raise exception 'a conversation needs another person' using errcode = '22023';
  end if;

  v_id := least(v_me::text, p_friend::text) || '_' || greatest(v_me::text, p_friend::text);

  insert into public.chats (id, from_id, to_id, friend_name, sender_name, users)
  values (
    v_id, v_me, p_friend, coalesce(p_friend_name, ''), coalesce(p_sender_name, ''),
    jsonb_build_object(v_me::text, null, p_friend::text, null))
  on conflict (id) do update set sender_name = excluded.sender_name;

  return v_id;
end;
$$;
