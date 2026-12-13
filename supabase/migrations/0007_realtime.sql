-- Realtime: the live screens.
--
-- Both apps read through Firestore `.snapshots()` on almost every screen, so
-- the move is not only a schema change, it is a change in how the screens get
-- their data. Supabase's equivalent is a realtime subscription on a table, and
-- it only fires for tables that are in the realtime publication.
--
-- Two settings per watched table:
--   * the table joins `supabase_realtime`, so its changes are broadcast;
--   * `replica identity full`, so the row that is broadcast carries every
--     column. With the default (primary key only) an update event would carry
--     the id and nothing else, and row level security, which decides per
--     subscriber whether a row may be sent, would have nothing to check
--     against. It also makes a delete event say what was deleted.
--
-- Realtime honours row level security: a subscriber receives a row only if the
-- policies in 0002_rls.sql would let that person select it. No separate
-- permission model is needed.
--
-- The views in 0004_views.sql are not in the publication, because views do not
-- broadcast. A screen that reads `orders_with_items` watches `orders` and
-- `order_items` and re-reads the view on either change.

do $$
declare
  t text;
  watched text[] := array[
    'profiles',     -- the shopper's own row, read once at sign in and watched
    'vendors',      -- the seller's own shop row
    'products',     -- catalogue, category screens, wishlist
    'cart',         -- the cart badge and the cart screen
    'orders',       -- both order lists and the order state buttons
    'order_items',  -- the seller's order list, and the order view
    'reviews',      -- stars on a product page
    'chats',        -- the conversation list and its last message
    'messages'      -- an open conversation
  ];
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    raise notice 'supabase_realtime publication not found; skipping (a plain Postgres has none)';
    return;
  end if;

  foreach t in array watched loop
    execute format('alter table public.%I replica identity full', t);

    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
      raise notice 'realtime: watching %', t;
    else
      raise notice 'realtime: % was already watched', t;
    end if;
  end loop;
end $$;
