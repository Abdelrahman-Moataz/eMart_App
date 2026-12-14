-- PARKED, NOT APPLIED. See parked/README.md for why.
--
-- A shop that has never had a vendors row can still add its first product.
--
-- products.vendor_id points at vendors, and the seller app writes that row at
-- sign-up. A seller account made any other way - created in the dashboard,
-- carried over from an older build, or a sign-up whose vendor write failed -
-- has no row there, so the product insert dies on products_vendor_id_fkey and
-- the app reports it as "This is no longer available."
--
-- There is nothing to backfill: a product row cannot already exist without its
-- vendor row, because the same foreign key refused it. And a blanket backfill
-- would be wrong in the other direction, because it would give every shopper
-- account a shop. So the row is made at the moment a shop first needs it.
--
-- Idempotent: create or replace, drop and recreate the trigger.

create or replace function public.vendor_for_new_product() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_email text := '';
  v_name  text;
begin
  if new.vendor_id is null then
    return new;
  end if;

  select coalesce(u.email, '') into v_email
    from auth.users u where u.id = new.vendor_id;
  v_email := coalesce(v_email, '');

  -- The shop's name is the one the seller typed (the app sends it as
  -- p_seller), then the address, then a plain default.
  v_name := coalesce(nullif(new.p_seller, ''),
                     nullif(split_part(v_email, '@', 1), ''),
                     'Shop');

  insert into public.vendors (id, vendor_name, email, shop_name, shop_desc)
  values (new.vendor_id, v_name, v_email, v_name, '')
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists vendor_for_new_product on public.products;
create trigger vendor_for_new_product
  before insert on public.products
  for each row execute function public.vendor_for_new_product();
