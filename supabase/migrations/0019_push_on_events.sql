-- What sends a notification: the three events he named.
--
-- The function is called by the database itself, not by the apps, so a
-- notification cannot be skipped by a phone that is asleep. pg_net makes the
-- call asynchronously: the write that caused it does not wait for FCM, and a
-- failed send cannot roll back an order or a message.
--
-- The URL and the key are read from settings so this file carries no secret:
--   alter database postgres set app.push_url = 'https://<ref>.supabase.co/functions/v1/send-push';
--   alter database postgres set app.push_key = '<the function key>';
create extension if not exists pg_net;

create or replace function public.push_notify(payload jsonb) returns void
language plpgsql security definer set search_path = public, net as $$
declare
  -- The function's own URL and the app's public key, with an override for a
  -- different project. Both are public values: the key is the one the apps
  -- already ship, and the URL is the function's address.
  url text := coalesce(
    nullif(current_setting('app.push_url', true), ''),
    'https://vlauhoffzecvrmzqslxc.supabase.co/functions/v1/send-push');
  key text := coalesce(
    nullif(current_setting('app.push_key', true), ''),
    'sb_publishable_olh_oTeuLwWoN_myn0I2cQ_SkenYm4X');
begin
  perform net.http_post(
    url := url,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || coalesce(key, '')
    ),
    body := payload
  );
exception when others then
  -- A notification must never break the thing it is about.
  raise warning 'push_notify: %', sqlerrm;
end;
$$;

-- A new order line: the seller hears about it.
create or replace function public.order_items_push() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  order_code text;
begin
  select o.order_code into order_code from public.orders o where o.id = new.order_id;
  perform public.push_notify(jsonb_build_object(
    'to_role', 'vendor',
    'to_id', new.vendor_id,
    'type', 'order',
    'id', new.order_id,
    'title', 'طلب جديد',
    'body', coalesce(order_code, '') || ' · ' || coalesce(new.title, '')
  ));
  return new;
end;
$$;

drop trigger if exists order_items_push on public.order_items;
create trigger order_items_push after insert on public.order_items
  for each row execute function public.order_items_push();

-- The order moving: the shopper hears about it.
create or replace function public.orders_status_push() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  what text;
begin
  if new.order_confirmed and not coalesce(old.order_confirmed, false) then
    what := 'تم تأكيد طلبك';
  elsif new.order_on_delivery and not coalesce(old.order_on_delivery, false) then
    what := 'طلبك في الطريق';
  elsif new.order_delivered and not coalesce(old.order_delivered, false) then
    what := 'تم توصيل طلبك';
  elsif new.order_returned and not coalesce(old.order_returned, false) then
    what := 'تم إرجاع طلبك';
  else
    return new;
  end if;
  perform public.push_notify(jsonb_build_object(
    'to_role', 'buyer',
    'to_id', new.order_by,
    'type', 'order',
    'id', new.id,
    'title', what,
    'body', coalesce(new.order_code, '')
  ));
  return new;
end;
$$;

drop trigger if exists orders_status_push on public.orders;
create trigger orders_status_push after update on public.orders
  for each row execute function public.orders_status_push();

-- A new message: whoever did not write it hears about it.
create or replace function public.messages_push() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  other uuid;
begin
  select m.user_id into other
    from public.chat_members m
   where m.chat_id = new.chat_id and m.user_id <> new.uid
   limit 1;
  if other is null then
    return new;
  end if;
  perform public.push_notify(jsonb_build_object(
    'to_role', 'any',
    'to_id', other,
    'type', 'chat',
    'id', new.chat_id,
    'title', 'رسالة جديدة',
    'body', left(coalesce(new.msg, ''), 80)
  ));
  return new;
end;
$$;

drop trigger if exists messages_push on public.messages;
create trigger messages_push after insert on public.messages
  for each row execute function public.messages_push();
