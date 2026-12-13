-- place_order must accept a 32-bit colour.
--
-- The columns are bigint (0010), but the function still cast the line's colour
-- to a 4-byte integer, so a real palette value (0xFFF44336 = 4294198070) was
-- refused by the function itself with "value out of range for type integer",
-- before the column ever saw it. This replaces the function with the same body
-- and the one cast widened.
--
-- Idempotent: create or replace.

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
      nullif(v_item->>'color', '')::bigint,
      coalesce(nullif(v_item->>'qty', '')::integer, 1),
      coalesce(v_item->>'tPrice', v_item->>'t_price', ''));
    v_pos := v_pos + 1;
  end loop;

  return v_id;
end;
$$;
