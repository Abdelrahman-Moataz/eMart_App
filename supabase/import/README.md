# Firestore to Supabase import

One script, `import.mjs`. It reads the Firestore project `shaped-network-323300` with the Admin SDK
and writes into the Supabase project with the service role key.

## What it carries

| Firestore | Supabase |
| --- | --- |
| `users/{uid}` | one `auth.users` row + `profiles` |
| `vendors/{uid}` | one `auth.users` row + `vendors` |
| `products/{id}` | `products` (id kept; base64 photos moved to Storage) |
| `cart/{id}` | `cart` (id kept) |
| `orders/{id}` | `orders` + one `order_items` row per line item (the `orders` array field) |
| `reviews/{productId_uid}` | `reviews` (id rebuilt with the new uid) |
| `chats/{id}` | `chats` + `chat_members` |
| `chats/{id}/messages/{id}` | `messages` (id kept) |

Every document id becomes the primary key, except `order_items`, which had no document of its own:
its id is derived from the order id and the line position, so a second run overwrites the same rows
instead of duplicating them.

## What it cannot carry

- **Passwords.** Firebase password hashes do not import into Supabase. Every imported account is
  created with `email_confirm: true` and no password, so people set one through "forgot password"
  in the app. Accounts with no email address in Firestore are skipped with a warning.
- **Firebase custom claims / security rules.** Rules are replaced by `../migrations/0002_rls.sql`.
- **Anything outside the collections above** (analytics, Firebase Storage, functions).

## Running it

```bash
cd supabase/import
npm install

export FIREBASE_KEY_FILE=/secure/service-account.json     # never inside the repo
export SUPABASE_URL=https://<project>.supabase.co
export SUPABASE_SERVICE_ROLE_KEY=...                       # server only, never in an app

node import.mjs --dry-run        # reads everything, writes nothing, counts and checks
node import.mjs                  # the import
node import.mjs --only=products  # one collection, useful when re-running a fix
```

The service role key bypasses row level security. It belongs on the machine running the import and
nowhere else.

## Re-running

Safe. Every write is an upsert on the original id, the uid translation is stored in
`legacy_users`, and images are addressed by the hash of their bytes, so the same photo is uploaded
once. Running the import twice in a row should leave the same rows.

Re-run it right before switching the apps over if anything was written to Firestore in between.

## Output

`import-report.json` next to the script: documents read per collection, storage uploads and bytes,
every warning (skipped rows, unresolved uids, orphaned line items) and any Firestore field the
import did not map, counted per collection. Nothing is dropped silently.

## Rollback

The import only inserts and updates. To start over:

```sql
truncate public.messages, public.chat_members, public.chats, public.reviews,
         public.order_items, public.orders, public.cart, public.products,
         public.vendors, public.profiles, public.legacy_users cascade;
```

Auth users are not removed by that statement; delete them in the Supabase dashboard if a clean
slate is needed.
