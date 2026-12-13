-- Photos move out of the documents and into two buckets.
--
-- Today every product and profile photo is a base64 JPEG data URI inside a
-- Firestore document: 600px wide, quality 60, re-squeezed under 140 KB, because
-- the free plan had no file storage at all. That is what keeps documents near
-- the 1 MiB limit, and it is the reason a product list is heavy to fetch.
--
-- Here each photo is an object, and the row holds its URL. Public read, because
-- the catalogue is public; writes only by the owner of the row it belongs to.

insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true),
       ('profile-images', 'profile-images', true)
on conflict (id) do nothing;

-- ------------------------------------------------------- product photos ----
-- Path: products/<vendor_id>/<product_id>/<n>.<ext>
-- The first folder is the vendor's uid, which is what the policy checks.
create policy product_images_read on storage.objects for select
  using (bucket_id = 'product-images');

create policy product_images_write on storage.objects for insert
  with check (
    bucket_id = 'product-images'
    and auth.uid() is not null
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy product_images_update on storage.objects for update
  using (
    bucket_id = 'product-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy product_images_delete on storage.objects for delete
  using (
    bucket_id = 'product-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ------------------------------------------------------- profile photos ----
-- Path: profiles/<uid>/avatar.<ext>  and  vendors/<uid>/avatar.<ext>
-- One bucket for both, so the same helper serves the shopper and the shop; the
-- second folder says which.
create policy profile_images_read on storage.objects for select
  using (bucket_id = 'profile-images');

create policy profile_images_write on storage.objects for insert
  with check (
    bucket_id = 'profile-images'
    and auth.uid() is not null
    and (storage.foldername(name))[2] = auth.uid()::text
  );

create policy profile_images_update on storage.objects for update
  using (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[2] = auth.uid()::text
  );

create policy profile_images_delete on storage.objects for delete
  using (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[2] = auth.uid()::text
  );
