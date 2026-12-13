-- The parts of the Firestore rules that a policy cannot express.
--
-- A row level security policy answers "may this row be touched". Three of the
-- app's rules answer a finer question - "may these columns be touched, by this
-- person, on this row" - and a policy cannot see the old row column by column.
-- Postgres does that with a trigger, which is what this file is.

-- ------------------------------------------------------------- products ----
-- Firestore:  allow update: if signedIn() && (
--                 resource.data.vendor_id == me()
--                 || request.resource.data.diff(resource.data)
--                      .affectedKeys().hasOnly(['p_wishlist']));
--
-- The vendor may change anything on their own product. Anyone else signed in
-- may change the wishlist array and nothing else.
create or replace function public.products_guard_update() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  changed text[];
begin
  -- No caller identity means the SQL editor or the service role, which bypass
  -- row level security entirely; the field guard is for signed-in people, as
  -- the Firestore rule was. Without this the seed could not re-run.
  if auth.uid() is null then
    return new;
  end if;

  if new.vendor_id is not distinct from auth.uid() then
    return new;                                   -- the owner: anything goes
  end if;

  select array_agg(key) into changed
  from jsonb_each(to_jsonb(new)) n
  where n.value is distinct from (to_jsonb(old) -> n.key);

  -- Generated columns are computed after a BEFORE trigger runs, so they read
  -- as changed when they are not; created_at is bookkeeping.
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

drop trigger if exists products_guard_update on public.products;
create trigger products_guard_update
  before update on public.products
  for each row execute function public.products_guard_update();

-- ---------------------------------------------------------------- orders ----
-- Firestore:  allow update: if me() in vendors && diff.affectedKeys().hasOnly(
--                 ['order_confirmed','order_on_delivery','order_delivered',
--                  'payment_status']);
--
-- A vendor may move an order forward and nothing else. A shopper may not edit
-- an order at all, even their own: the policy already refuses that, and this
-- trigger makes the field list explicit.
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
                           'order_delivered', 'payment_status']) then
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

-- --------------------------------------------------------------- reviews ----
-- Firestore:  allow update: if order_by == me() && diff.affectedKeys()
--                 .hasOnly(['rating','comment','updated_on']);
--
-- The shopper may change the stars and the words. Not the product, not the
-- author, not the original date.
create or replace function public.reviews_guard_update() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  changed text[];
begin
  if auth.uid() is null then
    new.updated_on := coalesce(new.updated_on, now());
    return new;                 -- SQL editor or service role: no field guard
  end if;

  select array_agg(key) into changed
  from jsonb_each(to_jsonb(new)) n
  where n.value is distinct from (to_jsonb(old) -> n.key);

  if changed is null or array_length(changed, 1) = 0 then
    return new;
  end if;

  if not (changed <@ array['rating', 'comment', 'updated_on']) then
    raise exception 'a review may only change its rating and comment'
      using errcode = '42501';
  end if;
  new.updated_on := now();
  return new;
end;
$$;

drop trigger if exists reviews_guard_update on public.reviews;
create trigger reviews_guard_update
  before update on public.reviews
  for each row execute function public.reviews_guard_update();

-- ------------------------------------------------ created_on, once only ----
-- Firestore wrote `created_on` with serverTimestamp() only when the review was
-- new (the app passed the field conditionally). Here the default covers the
-- insert, and the guard above leaves created_on alone on update.
create or replace function public.reviews_stamp_insert() returns trigger
language plpgsql as $$
begin
  new.created_on := coalesce(new.created_on, now());
  new.updated_on := coalesce(new.updated_on, now());
  return new;
end;
$$;

drop trigger if exists reviews_stamp_insert on public.reviews;
create trigger reviews_stamp_insert
  before insert on public.reviews
  for each row execute function public.reviews_stamp_insert();

-- ------------------------------------------------- chat membership on insert --
-- Firestore proved membership by reading the parent chat document inside the
-- message rule. Here the members are rows, and the person who opens a
-- conversation is a member of it. The seller is added by the same insert,
-- because the vendor is the other party named on the chat.
create or replace function public.chats_add_members() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.chat_members (chat_id, user_id)
  values (new.id, new.from_id), (new.id, new.to_id)
  on conflict do nothing;
  return new;
end;
$$;

drop trigger if exists chats_add_members on public.chats;
create trigger chats_add_members
  after insert on public.chats
  for each row execute function public.chats_add_members();

-- --------------------------------------------------------------- messages ----
-- Firestore: sendMsg() also wrote the conversation's last message and its
-- timestamp on the chat document, in a second write. Here it is one trigger,
-- so a message and the list preview cannot disagree.
create or replace function public.messages_touch_chat() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update public.chats
     set last_msg = new.msg,
         created_on = new.created_on
   where id = new.chat_id;
  return new;
end;
$$;

drop trigger if exists messages_touch_chat on public.messages;
create trigger messages_touch_chat
  after insert on public.messages
  for each row execute function public.messages_touch_chat();
