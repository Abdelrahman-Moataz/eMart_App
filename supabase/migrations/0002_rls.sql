-- Row level security: the same answers firestore.rules gave, row by row.
--
-- firestore.rules is the real specification of this app's permissions, so this
-- file is a transcription of it, one section at a time, with the Firestore
-- rule quoted above each policy. Where a rule cannot be expressed as a policy,
-- the trigger in 0003_triggers.sql enforces it instead, and the comment says
-- so.

-- A membership check that does not re-enter row level security. Without it,
-- the chat policies would query chat_members from inside chat_members' own
-- policy, and Postgres refuses that as infinite recursion.
create or replace function public.is_chat_member(p_chat text, p_user uuid)
returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.chat_members m
    where m.chat_id = p_chat and m.user_id = p_user
  );
$$;

alter table public.profiles      enable row level security;
alter table public.vendors       enable row level security;
alter table public.products      enable row level security;
alter table public.cart          enable row level security;
alter table public.orders        enable row level security;
alter table public.order_items   enable row level security;
alter table public.reviews       enable row level security;
alter table public.chats         enable row level security;
alter table public.chat_members  enable row level security;
alter table public.messages      enable row level security;
alter table public.legacy_users  enable row level security;

-- ------------------------------------------------------------- shoppers ----
-- Firestore:  match /users/{uid} {
--               allow read: if isSelf(uid);
--               allow create: if isSelf(uid) && noPassword();
--               allow update: if isSelf(uid) && noPassword();
--               allow delete: if false;
--             }
-- `noPassword` has nothing to enforce: there is no password column anywhere,
-- and passwords live in auth.users, hashed.
create policy profiles_read   on public.profiles for select using (id = auth.uid());
create policy profiles_insert on public.profiles for insert with check (id = auth.uid());
create policy profiles_update on public.profiles for update
  using (id = auth.uid()) with check (id = auth.uid());
-- no delete policy: deleting is refused, as in the rules.

-- -------------------------------------------------------------- vendors ----
-- Firestore:  match /vendors/{uid} { ... same shape as users ... }
create policy vendors_read   on public.vendors for select using (id = auth.uid());
create policy vendors_insert on public.vendors for insert with check (id = auth.uid());
create policy vendors_update on public.vendors for update
  using (id = auth.uid()) with check (id = auth.uid());

-- ------------------------------------------------------------- products ----
-- Firestore:  allow read: if true;
--               allow create: if signedIn() && vendor_id == me();
--               allow update: if signedIn() && (
--                   resource.data.vendor_id == me()
--                   || diff.affectedKeys().hasOnly(['p_wishlist']));
--               allow delete: if resource.data.vendor_id == me();
create policy products_read on public.products for select using (true);

create policy products_insert on public.products for insert
  with check (auth.uid() is not null and vendor_id = auth.uid());

-- The owner branch is a policy. The other branch - any signed-in shopper
-- changing only p_wishlist - cannot be a policy, because a policy cannot
-- compare the old and the new row column by column. It is enforced by
-- products_guard_update() in 0003_triggers.sql, which is why this policy is
-- deliberately wide.
create policy products_update on public.products for update
  using (auth.uid() is not null) with check (auth.uid() is not null);

create policy products_delete on public.products for delete
  using (vendor_id = auth.uid());

-- ------------------------------------------------------------------ cart ----
-- Firestore:  allow read, update, delete: if resource.data.added_by == me();
--               allow create: if request.resource.data.added_by == me();
create policy cart_read   on public.cart for select using (added_by = auth.uid());
create policy cart_insert on public.cart for insert with check (added_by = auth.uid());
create policy cart_update on public.cart for update
  using (added_by = auth.uid()) with check (added_by = auth.uid());
create policy cart_delete on public.cart for delete using (added_by = auth.uid());

-- ---------------------------------------------------------------- orders ----
-- Firestore:  allow create: if order_by == me();
--               allow read: if order_by == me() || me() in vendors;
--               allow update: if me() in vendors && diff.affectedKeys()
--                   .hasOnly(['order_confirmed','order_on_delivery',
--                             'order_delivered','payment_status']);
--               allow delete: if false;
create policy orders_insert on public.orders for insert
  with check (auth.uid() is not null and order_by = auth.uid());

create policy orders_read on public.orders for select using (
  order_by = auth.uid()
  or exists (
    select 1 from public.order_items i
    where i.order_id = public.orders.id and i.vendor_id = auth.uid()
  )
);

-- Field allowlist enforced by orders_guard_update() in 0003_triggers.sql.
create policy orders_update on public.orders for update
  using (
    exists (
      select 1 from public.order_items i
      where i.order_id = public.orders.id and i.vendor_id = auth.uid()
    )
  )
  with check (true);

-- ----------------------------------------------------------- order items ----
-- The line items follow their order: a shopper sees the items of their own
-- order, a vendor sees the items that are theirs.
-- Local, on purpose: order_by is copied onto the row, so this policy never
-- reads orders and orders' policy can read order_items without recursing.
create policy order_items_read on public.order_items for select using (
  order_by = auth.uid() or vendor_id = auth.uid()
);

create policy order_items_insert on public.order_items for insert with check (
  order_by = auth.uid()
);

-- --------------------------------------------------------------- reviews ----
-- Firestore:  allow read: if true;
--               allow create: if order_by == me() && rating is int && 1..5
--                   && comment is string && size <= 500
--                   && reviewId == product_id + '_' + me();
--               allow update: if order_by == me() && diff.affectedKeys()
--                   .hasOnly(['rating','comment','updated_on']) && same checks;
--               allow delete: if false;
create policy reviews_read on public.reviews for select using (true);

create policy reviews_insert on public.reviews for insert with check (
  auth.uid() is not null
  and order_by = auth.uid()
  and rating between 1 and 5
  and length(comment) <= 500
  and id = product_id || '_' || auth.uid()::text
);

-- The column allowlist (rating, comment, updated_on only) is the trigger
-- reviews_guard_update() in 0003_triggers.sql; the value checks stay here.
create policy reviews_update on public.reviews for update
  using (order_by = auth.uid())
  with check (
    order_by = auth.uid()
    and rating between 1 and 5
    and length(comment) <= 500
  );

-- ----------------------------------------------------------------- chats ----
-- Firestore:  allow read, update: if fromId == me() || toId == me();
--               allow create: if fromId == me() && me() in users;
--               allow delete: if false;
create policy chats_read on public.chats for select using (
  from_id = auth.uid() or to_id = auth.uid()
  or public.is_chat_member(id, auth.uid())
);

create policy chats_insert on public.chats for insert with check (
  auth.uid() is not null and from_id = auth.uid()
);

create policy chats_update on public.chats for update
  using (
    from_id = auth.uid() or to_id = auth.uid()
    or public.is_chat_member(id, auth.uid())
  )
  with check (true);

-- ---------------------------------------------------------- chat members ----
-- Not a Firestore collection: this is how "me in users" is stored. A member
-- can see who else is in a conversation they belong to.
create policy chat_members_read on public.chat_members for select using (
  user_id = auth.uid() or public.is_chat_member(chat_id, auth.uid())
);

-- Membership is written when the conversation is created, by the person who
-- creates it, and never afterwards.
create policy chat_members_insert on public.chat_members for insert with check (
  exists (
    select 1 from public.chats c
    where c.id = public.chat_members.chat_id and c.from_id = auth.uid()
  )
);

-- -------------------------------------------------------------- messages ----
-- Firestore:  allow read, create: if me() in (get(chats/chatId).data.users);
--               allow update, delete: if false;
create policy messages_read on public.messages for select using (
  public.is_chat_member(chat_id, auth.uid())
);

create policy messages_insert on public.messages for insert with check (
  uid = auth.uid() and public.is_chat_member(chat_id, auth.uid())
);

-- ----------------------------------------------------------- legacy users ----
-- The import's own bookkeeping. Nothing in either app reads it; it exists so a
-- second run can translate the same Firebase uid to the same Supabase user.
create policy legacy_users_read on public.legacy_users for select using (false);
