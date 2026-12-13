-- Photos move out of the documents and into two buckets.
--
-- Today every product and profile photo is a base64 JPEG data URI inside a
-- Firestore document: 600px wide, quality 60, re-squeezed under 140 KB, because
-- the free plan had no file storage at all. That is what keeps documents near
-- the 1 MiB limit, and it is the reason a product list is heavy to fetch.
--
-- Here each photo is an object, and the row holds its URL. Public read, because
-- the catalogue is public; writes only by the owner of the row it belongs to.

-- The buckets. A hosted project's storage schema is owned by the storage
-- admin, so this is guarded too: if it is refused, create the two buckets by
-- hand (Storage > New bucket, public), with the names printed below.
do $buckets$
begin
  insert into storage.buckets (id, name, public)
  values ('product-images', 'product-images', true),
         ('profile-images', 'profile-images', true)
  on conflict (id) do nothing;
exception
  when insufficient_privilege then
    raise notice 'buckets not created: make two public buckets named product-images and profile-images in the dashboard.';
end
$buckets$;

-- ------------------------------------------------------------- policies ----
-- The product path is products/<vendor_id>/<file>, so a shop's id is the SECOND
-- folder of the path. Checking the first folder compared the literal 'products'
-- to a uuid, which no shop could satisfy: every product photo upload was
-- refused. The profile path is profiles/<uid>/<file>, where the id is also the
-- second folder, so both buckets check the same position.
-- On a hosted project storage.objects belongs to the storage admin, and the
-- SQL editor may not be allowed to add policies to it. Each policy is created
-- on its own so that a refusal is reported as a notice instead of stopping the
-- migration: if you see "storage policies were not created" below, add them in
-- the dashboard under Storage > Policies, using the definitions printed here.
do $storage$
declare
  stmt text;
  failed text[] := '{}';
  all_policies text[] := array[
    $p$create policy product_images_read on storage.objects for select
  using (bucket_id = 'product-images')$p$,
    $p$create policy product_images_write on storage.objects for insert
  with check (
    bucket_id = 'product-images'
    and auth.uid() is not null
    and (storage.foldername(name))[2] = auth.uid()::text
  )$p$,
    $p$create policy product_images_update on storage.objects for update
  using (
    bucket_id = 'product-images'
    and (storage.foldername(name))[2] = auth.uid()::text
  )$p$,
    $p$create policy product_images_delete on storage.objects for delete
  using (
    bucket_id = 'product-images'
    and (storage.foldername(name))[2] = auth.uid()::text
  )$p$,
    $p$create policy profile_images_read on storage.objects for select
  using (bucket_id = 'profile-images')$p$,
    $p$create policy profile_images_write on storage.objects for insert
  with check (
    bucket_id = 'profile-images'
    and auth.uid() is not null
    and (storage.foldername(name))[2] = auth.uid()::text
  )$p$,
    $p$create policy profile_images_update on storage.objects for update
  using (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[2] = auth.uid()::text
  )$p$,
    $p$create policy profile_images_delete on storage.objects for delete
  using (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[2] = auth.uid()::text
  )$p$
  ];
begin
  foreach stmt in array all_policies loop
    begin
      execute stmt;
    exception
      when insufficient_privilege then
        failed := failed || stmt;
      when duplicate_object then
        null;                      -- already there, which is fine
    end;
  end loop;

  if array_length(failed, 1) is not null then
    raise notice 'storage policies were not created (no privilege on storage.objects).';
    raise notice 'Add these in the dashboard under Storage > Policies:';
    foreach stmt in array failed loop
      raise notice '%', stmt;
    end loop;
  end if;
end
$storage$;
