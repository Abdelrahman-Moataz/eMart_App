-- Delivery priced by where the customer is.
--
-- Until now there was no delivery cost at all: the order total was the sum of
-- the items and the shop argued about the rest on the phone. The price now
-- comes from a table the shop owns, one row per governorate, and the order
-- records what was charged and for where.
--
-- All 27 governorates are seeded with a starting fee the shop can change. The
-- numbers are a sensible split by distance from Cairo, not a market rate: the
-- shop sets its own.

create table if not exists public.delivery_zones (
  code      text primary key,          -- cairo, giza, ...
  name_ar   text not null,
  name_en   text not null,
  fee       numeric(10, 2) not null default 0 check (fee >= 0),
  eta_days  integer not null default 2 check (eta_days >= 0),
  active    boolean not null default true,
  updated_at timestamptz not null default now()
);

insert into public.delivery_zones (code, name_ar, name_en, fee, eta_days) values
  ('cairo',        'القاهرة',        'Cairo',         40, 1),
  ('giza',         'الجيزة',         'Giza',          40, 1),
  ('qalyubia',     'القليوبية',      'Qalyubia',      40, 1),
  ('alexandria',   'الإسكندرية',     'Alexandria',    55, 2),
  ('dakahlia',     'الدقهلية',       'Dakahlia',      55, 2),
  ('gharbia',      'الغربية',        'Gharbia',       55, 2),
  ('menofia',      'المنوفية',       'Menofia',       55, 2),
  ('sharqia',      'الشرقية',        'Sharqia',       55, 2),
  ('beheira',      'البحيرة',        'Beheira',       55, 2),
  ('kafr_el_sheikh','كفر الشيخ',     'Kafr El Sheikh',55, 2),
  ('damietta',     'دمياط',          'Damietta',      55, 2),
  ('port_said',    'بورسعيد',        'Port Said',     55, 2),
  ('ismailia',     'الإسماعيلية',    'Ismailia',      55, 2),
  ('suez',         'السويس',         'Suez',          55, 2),
  ('fayoum',       'الفيوم',         'Fayoum',        70, 3),
  ('beni_suef',    'بني سويف',       'Beni Suef',     70, 3),
  ('minya',        'المنيا',         'Minya',         70, 3),
  ('assiut',       'أسيوط',          'Assiut',        70, 3),
  ('sohag',        'سوهاج',          'Sohag',         70, 3),
  ('qena',         'قنا',            'Qena',          70, 3),
  ('luxor',        'الأقصر',         'Luxor',         70, 3),
  ('aswan',        'أسوان',          'Aswan',         70, 3),
  ('red_sea',      'البحر الأحمر',   'Red Sea',       95, 4),
  ('new_valley',   'الوادي الجديد',  'New Valley',    95, 4),
  ('matrouh',      'مطروح',          'Matrouh',       95, 4),
  ('north_sinai',  'شمال سيناء',     'North Sinai',   95, 4),
  ('south_sinai',  'جنوب سيناء',     'South Sinai',   95, 4)
on conflict (code) do nothing;

alter table public.delivery_zones enable row level security;

-- Everyone signed in can read the prices: the customer has to see the fee
-- before ordering. Only a shop can change them.
drop policy if exists delivery_zones_read on public.delivery_zones;
create policy delivery_zones_read on public.delivery_zones
  for select to authenticated using (true);

drop policy if exists delivery_zones_write on public.delivery_zones;
create policy delivery_zones_write on public.delivery_zones
  for all to authenticated
  using (exists (select 1 from public.vendors v where v.id = auth.uid()))
  with check (exists (select 1 from public.vendors v where v.id = auth.uid()));

-- What was charged, and for where. Kept on the order itself so an old order
-- still says what it cost after the shop changes its prices.
alter table public.orders
  add column if not exists delivery_governorate text,
  add column if not exists delivery_fee        numeric(10, 2) not null default 0,
  add column if not exists subtotal            numeric(10, 2) not null default 0;

comment on column public.orders.delivery_fee is
  'Delivery charged on this order, copied from delivery_zones when it was placed.';
comment on column public.orders.subtotal is
  'Items only, before delivery. total_amount is this plus delivery_fee.';

-- One call that says what delivery would cost for a governorate. The app asks
-- this before the order exists, so the customer sees the number in the total.
create or replace function public.delivery_quote(p_governorate text)
returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'code', z.code,
    'name_ar', z.name_ar,
    'name_en', z.name_en,
    'fee', z.fee,
    'eta_days', z.eta_days
  )
  from public.delivery_zones z
  where z.code = p_governorate and z.active
$$;

-- The order is priced by the database, not by the app: the app sends the items
-- and the governorate, and the fee and the total come from the table. A client
-- that sends its own total is ignored.
create or replace function public.place_order(p_order jsonb, p_items jsonb)
returns text
language plpgsql security invoker set search_path = public as $$
declare
  v_id     text := public.doc_id();
  v_me     uuid := auth.uid();
  v_item   jsonb;
  v_pos    integer := 0;
  v_gov    text := nullif(p_order->>'delivery_governorate', '');
  v_fee    numeric(10, 2) := 0;
  v_sub    numeric(10, 2) := 0;
begin
  if v_me is null then
    raise exception 'sign in to place an order' using errcode = '42501';
  end if;
  if p_items is null or jsonb_array_length(p_items) = 0 then
    raise exception 'an order needs at least one item' using errcode = '22023';
  end if;

  if v_gov is not null then
    select z.fee into v_fee
      from public.delivery_zones z
     where z.code = v_gov and z.active;
    if v_fee is null then
      raise exception 'no delivery to %', v_gov using errcode = '22023';
    end if;
  end if;

  select coalesce(sum(
           coalesce(nullif(regexp_replace(coalesce(i->>'tPrice', i->>'t_price', '0'),
                                          '[^0-9.]', '', 'g'), '')::numeric, 0)
           * coalesce(nullif(i->>'qty', '')::integer, 1)), 0)
    into v_sub
    from jsonb_array_elements(p_items) i;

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
    order_placed, total_amount, delivery_governorate, delivery_fee, subtotal)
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
    trim_scale(v_sub + v_fee)::text,
    v_gov,
    v_fee,
    v_sub);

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
