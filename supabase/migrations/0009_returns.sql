-- A returned order is a real state, so the shop may set it.
--
-- The Firestore rules allowed a vendor to change four fields on an order and
-- not this one, which made the seller app's return switch a button that could
-- only ever be refused. A return happens to a shop; the switch should work.
--
-- This replaces the guard from 0003 with the same list plus `order_returned`.
-- Nothing else about the order rules changes: a shopper still cannot edit an
-- order at all, and a vendor still cannot touch the code, the address, the
-- total or the line items.

create or replace function public.orders_guard_update() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  changed text[];
begin
  if auth.uid() is null then
    return new;                 -- SQL editor or service role: no field guard
  end if;

  select array_agg(key) into changed
  from jsonb_each(to_jsonb(new)) n
  where n.value is distinct from (to_jsonb(old) -> n.key);

  -- created_at is bookkeeping, not content; nothing in the app writes it.
  changed := array_remove(changed, 'created_at');
  if changed is null or array_length(changed, 1) = 0 then
    return new;
  end if;

  if not (changed <@ array['order_confirmed', 'order_on_delivery',
                           'order_delivered', 'payment_status',
                           'order_returned']) then
    raise exception 'only the order state may change, not %', array_to_string(changed, ', ')
      using errcode = '42501';
  end if;
  return new;
end;
$$;

drop trigger if exists orders_guard_update on public.orders;
create trigger orders_guard_update
  before update on public.orders
  for each row execute function public.orders_guard_update();

-- `orders_with_items` selects `o.*`, so it already carries order_returned; this
-- recreates it anyway so the view's own definition says what it returns, and a
-- future change to the column list cannot silently drop the flag.
create or replace view public.orders_with_items
with (security_invoker = true) as
select
  o.*,
  coalesce(items.items, '[]'::jsonb)    as orders,
  coalesce(items.vendors, '{}'::text[]) as vendors
from public.orders o
left join lateral (
  select
    jsonb_agg(
      jsonb_build_object(
        'id', i.id,
        'title', i.title,
        'img', i.img,
        'color', i.color,
        'qty', i.qty,
        'tPrice', i.t_price,
        'vendor_id', i.vendor_id
      )
      order by i.position
    ) as items,
    array_agg(distinct i.vendor_id::text) as vendors
  from public.order_items i
  where i.order_id = o.id
) items on true;
