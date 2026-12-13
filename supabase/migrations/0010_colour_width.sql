-- Colours are 32-bit ARGB integers, and they need room for 32 bits.
--
-- The seller app stores the palette value it shows on the product screen:
-- 0xFFF44336 is 4294198070, which does not fit in a 4-byte integer. On a
-- project where these columns were created as `integer`, saving a product
-- colour or an order line with one fails with "value out of range for type
-- integer", which reaches the app as a refused write.
--
-- A view that selects the column has to be dropped and re-created around the
-- change; both are rebuilt here with exactly the definitions they had in
-- 0004_views.sql and 0009_returns.sql. Idempotent: widening an already-bigint
-- column changes nothing, and both views are replaced either way.

drop view if exists public.catalogue;
drop view if exists public.orders_with_items;

alter table public.products     alter column p_colors type bigint[] using p_colors::bigint[];
alter table public.cart         alter column color    type bigint   using color::bigint;
alter table public.order_items  alter column color    type bigint   using color::bigint;

-- --------------------------------------------------------------- views ----
create view public.orders_with_items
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

create view public.catalogue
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
