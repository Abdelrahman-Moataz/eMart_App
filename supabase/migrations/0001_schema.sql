-- Ordbek: the schema behind both apps.
--
-- Two Flutter apps (shopper and seller) shared one Firestore database of seven
-- collections. This is that model in Postgres. Two rules were followed:
--
--   1. Document ids are kept as the primary keys, as text. Firestore's
--      automatic ids are 20 characters, not uuids, so the id column is text
--      and the import carries every id over unchanged. Screens that hold an id
--      keep working.
--   2. Column names are the field names the apps already read (`p_name`,
--      `order_by`, `last_msg`). A row can be handed to the existing screens as
--      a map with almost no translation, and the import is a copy rather than
--      a renaming exercise.
--
-- The one structural change: an order's line items were an array inside the
-- order document. They are rows in order_items here, because the seller has to
-- find "my orders" and "my line items", which an array cannot be indexed for.
-- supabase/migrations/0004_views.sql rebuilds the old array shape for the app.

-- gen_random_uuid() is core from Postgres 13, so no extension is needed here.

-- Firestore-style document id: 20 characters from the same alphabet the
-- client SDK uses, so ids created in the app look like the ones already there.
create or replace function public.doc_id() returns text
language sql volatile as $$
  select string_agg(
           substr('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789',
                  1 + floor(random() * 58)::int, 1),
           '')
  from generate_series(1, 20);
$$;

-- ---------------------------------------------------------------- shoppers --
-- Firestore: users/{uid}
create table public.profiles (
  id             uuid primary key references auth.users (id) on delete cascade,
  name           text not null default '',
  email          text not null default '',
  image_url      text not null default '',
  cart_count     text not null default '00',
  wishlist_count text not null default '00',
  order_count    text not null default '00',
  created_at     timestamptz not null default now()
);

-- ----------------------------------------------------------------- vendors --
-- Firestore: vendors/{uid}
create table public.vendors (
  id           uuid primary key references auth.users (id) on delete cascade,
  vendor_name  text not null default '',
  email        text not null default '',
  image_url    text not null default '',
  shop_name    text,
  shop_address text,
  shop_mobile  text,
  shop_website text,
  shop_desc    text,
  created_at   timestamptz not null default now()
);

-- ---------------------------------------------------------------- products --
-- Firestore: products/{id}
create table public.products (
  id            text primary key default public.doc_id(),
  vendor_id     uuid references public.vendors (id) on delete set null,
  p_name        text not null default '',
  p_desc        text not null default '',
  -- Prices and stock stay text because the app has always written them as
  -- text and reads them through tolerant helpers. price_value is derived for
  -- anything that needs arithmetic (reporting, stock).
  p_price       text not null default '',
  p_quantity    text not null default '',
  price_value   numeric generated always as (
                  nullif(regexp_replace(coalesce(p_price, ''), '[^0-9.]', '', 'g'), '')::numeric
                ) stored,
  stock_value   integer generated always as (
                  nullif(regexp_replace(coalesce(p_quantity, ''), '[^0-9-]', '', 'g'), '')::integer
                ) stored,
  p_category    text not null default '',
  p_subcategory text not null default '',
  p_seller      text not null default '',
  p_rating      text not null default '',
  p_imgs        text[] not null default '{}',
  -- Colours are the seller app's ARGB ints (0xFFF44336 = 4285814070),
  -- which do not fit in int4. bigint holds them as Dart wrote them.
  p_colors      bigint[] not null default '{}',
  p_wishlist    text[] not null default '{}',
  is_featured   boolean not null default false,
  featured_id   text not null default '',
  -- The import keeps the original inline images here so nothing is lost if a
  -- data URI fails to move to Storage.
  legacy_p_imgs text[],
  created_at    timestamptz not null default now()
);

create index products_vendor_idx      on public.products (vendor_id);
create index products_category_idx    on public.products (p_category);
create index products_subcategory_idx on public.products (p_subcategory);
create index products_featured_idx    on public.products (is_featured) where is_featured;
create index products_wishlist_idx    on public.products using gin (p_wishlist);

-- -------------------------------------------------------------------- cart --
-- Firestore: cart/{id}
create table public.cart (
  id          text primary key default public.doc_id(),
  added_by    uuid not null references public.profiles (id) on delete cascade,
  vendor_id   uuid references public.vendors (id) on delete set null,
  title       text not null default '',
  img         text not null default '',
  seller_name text not null default '',
  color       bigint,     -- ARGB, as the seller app writes it
  qty         integer not null default 1,
  t_price     text not null default '',
  is_featured boolean not null default false,
  created_at  timestamptz not null default now()
);

create index cart_added_by_idx on public.cart (added_by);

-- ------------------------------------------------------------------ orders --
-- Firestore: orders/{id}
create table public.orders (
  id                  text primary key default public.doc_id(),
  order_code          text not null default '',
  order_date          timestamptz,
  order_by            uuid not null references public.profiles (id) on delete cascade,
  order_by_name       text not null default '',
  order_by_email      text not null default '',
  order_by_address    text not null default '',
  order_by_state      text not null default '',
  order_by_city       text not null default '',
  order_by_phone      text not null default '',
  order_by_postalcode text not null default '',
  shipping_method     text not null default '',
  payment_method      text not null default '',
  payment_status      text not null default 'unpaid',
  order_placed        boolean not null default true,
  order_confirmed     boolean not null default false,
  order_on_delivery   boolean not null default false,
  order_delivered     boolean not null default false,
  order_returned      boolean not null default false,
  total_amount        text not null default '',
  created_at          timestamptz not null default now()
);

create index orders_order_by_idx on public.orders (order_by);
create index orders_date_idx     on public.orders (order_date desc);

-- The line items that used to live in orders.orders[].
create table public.order_items (
  id         text primary key default public.doc_id(),
  order_id   text not null references public.orders (id) on delete cascade,
  vendor_id  uuid references public.vendors (id) on delete set null,
  -- Copied from the order. It is here so the line item's own policies are
  -- local: a policy that read orders would make orders' policy read
  -- order_items, and Postgres answers that with "infinite recursion detected
  -- in policy" (which is exactly what happened the first time these policies
  -- were run).
  order_by   uuid not null references public.profiles (id) on delete cascade,
  position   integer not null default 0,
  title      text not null default '',
  img        text not null default '',
  color      bigint,      -- ARGB, as the seller app writes it
  qty        integer not null default 1,
  t_price    text not null default ''
);

create index order_items_order_idx  on public.order_items (order_id);
create index order_items_buyer_idx  on public.order_items (order_by);
create index order_items_vendor_idx on public.order_items (vendor_id);

-- ----------------------------------------------------------------- reviews --
-- Firestore: reviews/{productId_uid}
create table public.reviews (
  id         text primary key,
  product_id text not null references public.products (id) on delete cascade,
  vendor_id  uuid references public.vendors (id) on delete set null,
  order_by   uuid not null references public.profiles (id) on delete cascade,
  name       text not null default '',
  rating     integer not null check (rating between 1 and 5),
  comment    text not null default '' check (length(comment) <= 500),
  created_on timestamptz not null default now(),
  updated_on timestamptz not null default now()
);

create index reviews_vendor_idx  on public.reviews (vendor_id);
create index reviews_product_idx on public.reviews (product_id);
create index reviews_order_by_idx on public.reviews (order_by);

-- ------------------------------------------------------------------- chats --
-- Firestore: chats/{uidA_uidB}
create table public.chats (
  id          text primary key,
  from_id     uuid not null references public.profiles (id) on delete cascade,
  to_id       uuid not null references public.vendors (id) on delete cascade,
  friend_name text not null default '',
  sender_name text not null default '',
  last_msg    text not null default '',
  -- Kept because the apps read it; membership itself is chat_members.
  users       jsonb not null default '{}'::jsonb,
  created_on  timestamptz,
  created_at  timestamptz not null default now()
);

create index chats_from_idx on public.chats (from_id);
create index chats_to_idx   on public.chats (to_id);

-- Membership as rows: a row-level security policy cannot look inside a jsonb
-- map cheaply, and the Firestore rules needed a get() on the parent document
-- for every message write. This is the same fact, indexed.
create table public.chat_members (
  chat_id text not null references public.chats (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  primary key (chat_id, user_id)
);

create index chat_members_user_idx on public.chat_members (user_id);

-- Firestore: chats/{id}/messages/{id}
create table public.messages (
  id         text primary key default public.doc_id(),
  chat_id    text not null references public.chats (id) on delete cascade,
  uid        uuid not null references auth.users (id) on delete cascade,
  msg        text not null default '',
  created_on timestamptz not null default now()
);

create index messages_chat_idx on public.messages (chat_id, created_on);

-- ------------------------------------------------------------------ import --
-- What the Firestore import needs to remember between runs, so it can be run
-- twice without duplicating anything and can translate Firebase uids into
-- Supabase auth uids.
create table public.legacy_users (
  firebase_uid text primary key,
  supabase_id  uuid not null unique references auth.users (id) on delete cascade,
  email        text not null default '',
  imported_at  timestamptz not null default now()
);
