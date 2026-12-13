-- The shapes the apps already read, rebuilt on top of the tables.
--
-- Two things the screens rely on no longer exist as stored columns:
--   * orders.orders  - the line items, now rows in order_items
--   * orders.vendors - the vendor uids on the order, now order_items.vendor_id
--
-- These views put both back, so a screen that reads an order can keep reading
-- `row['orders']` and `row['vendors']` as a JSON array while the data behind it
-- is normalised and indexable. Views run with the permissions of the person
-- querying them, so row level security on the tables still applies.

create or replace view public.orders_with_items
with (security_invoker = true) as
select
  o.*,
  coalesce(items.items, '[]'::jsonb)   as orders,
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

-- The seller's order list: the orders that contain at least one of my line
-- items, newest first. Firestore did this with `vendors arrayContains uid`.
create or replace view public.my_vendor_orders
with (security_invoker = true) as
select distinct on (o.id) o.*
from public.orders o
join public.order_items i on i.order_id = o.id
where i.vendor_id = auth.uid()
order by o.id, o.order_date desc nulls last;

-- The catalogue row as the shopper screens expect it, with the seller's name
-- and the photo list in the same shape as before.
create or replace view public.catalogue
with (security_invoker = true) as
select
  p.id            as _id,
  p.p_name,
  p.p_price,
  p.p_quantity,
  p.p_category,
  p.p_subcategory,
  p.p_desc,
  p.p_seller,
  p.p_rating,
  p.p_imgs,
  p.p_colors,
  p.p_wishlist,
  p.is_featured,
  p.vendor_id,
  p.price_value,
  p.stock_value
from public.products p;
