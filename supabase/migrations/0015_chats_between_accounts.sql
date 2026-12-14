-- A shop can start a conversation with a shopper.
--
-- chats.to_id pointed at vendors, which is fine while every conversation runs
-- from shopper to shop: the shopper is from_id and the shop is to_id. The
-- moment a shop opens one, from_id is the shop and to_id is the shopper, and
-- the insert is refused because a shopper is not a vendor:
--
--   insert or update on table "chats" violates foreign key constraint
--   "chats_to_id_fkey"
--
-- Both sides of a conversation are accounts, and since 0013 every account has
-- a profile row, so the constraint points there instead. Every existing row
-- still validates: each vendor id is also a profile id.
--
-- Idempotent: the constraint is dropped and recreated.

alter table public.chats drop constraint if exists chats_to_id_fkey;

alter table public.chats
  add constraint chats_to_id_fkey
  foreign key (to_id) references public.profiles (id) on delete cascade;
