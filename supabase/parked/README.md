# Parked: written, deliberately not applied

Nothing here is part of the applied set. `supabase/migrations/` is the applied
set; this folder is not run by the local test runner and is not handed to the
dashboard operator. Keep it that way: a migration that was decided against must
not be merged as though it had been run.

## 0014_a_shop_gets_a_vendors_row.sql

A before-insert trigger on `products` that writes the missing `vendors` row, so
a seller account made outside the seller app (created in the dashboard, carried
over from an older build, or a sign-up whose vendor write failed) can add its
first product. Without it that insert dies on `products_vendor_id_fkey`, which
the app reports as "This is no longer available." - the same sentence a missing
`profiles` row gave a shopper, which is what 0012 and 0013 fixed on the buyer
side.

**Parked on Dec 14, 2026, on purpose.** The products insert policy is
`vendor_id = auth.uid()`, so that foreign key was the only thing stopping any
signed-in account from opening a shop of its own. The seller app already writes
its `vendors` row at sign-up, so the gap only bites accounts made another way.
The decision: do not loosen that wall for an edge case. If a real seller account
ever hits it, fix that account with a single `insert into public.vendors`, not
the policy.

There is deliberately no backfill: a product row cannot exist without its vendor
row (the same foreign key refused it), and giving every account a `vendors` row
would turn shoppers into shops in a catalogue that lists shops.

`vendor_for_first_product_test.sql` is parked with it, and `tests/rls_test.sql`
keeps the strict assertion that only a real vendor can create a product.

To bring it back: move both files into `migrations/` and `tests/`, and swap the
assertion in `rls_test.sql` back to the weaker pair (a stranger cannot list in
another shop; listing under their own id opens a shop of their own).
