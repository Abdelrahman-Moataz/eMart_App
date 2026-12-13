# Moving Ordbek from Firestore to Supabase

Design only. Nothing here has been applied to a live Supabase project, and no app code has changed:
both apps still run on Firestore, untouched.

What is in this folder:

| File | What it is |
| --- | --- |
| `migrations/0001_schema.sql` | tables, keys, indexes |
| `migrations/0002_rls.sql` | row level security, transcribed from `firestore.rules` |
| `migrations/0003_triggers.sql` | the rules a policy cannot express |
| `migrations/0004_views.sql` | the shapes the screens already read |
| `migrations/0005_storage.sql` | the two image buckets and their policies |
| `migrations/0006_rpcs.sql` | the two multi-row writes, as one call each |
| `migrations/0007_realtime.sql` | the watched tables, for the live screens |
| `tests/rls_test.sql` | the policy test suite (one transaction, rolled back) |
| `tests/run-local.sh` | how to run the tests on a local Postgres |
| `import/` | the Firestore to Supabase import script |

## 1. The schema

Seven Firestore collections, ten tables.

| Firestore | Table | Key |
| --- | --- | --- |
| `users/{uid}` | `profiles` | the Supabase user id |
| `vendors/{uid}` | `vendors` | the Supabase user id |
| `products/{id}` | `products` | the document id, unchanged |
| `cart/{id}` | `cart` | the document id, unchanged |
| `orders/{id}` | `orders` + `order_items` | the document id, unchanged |
| `reviews/{productId_uid}` | `reviews` | `product_id || '_' || user_id`, as before |
| `chats/{id}` | `chats` + `chat_members` | the two user ids, in a fixed order |
| `chats/{id}/messages/{id}` | `messages` | the document id, unchanged |

The document id is the primary key everywhere, so the app's own ids keep working and the import is
an upsert rather than a re-key. Two things had to be split, because Postgres has no array-of-object
field that can be indexed or authorised:

- **`orders.orders`** was an array of line items inside the order. It is now `order_items` rows. The
  view `orders_with_items` puts the array back, so a screen that reads `row['orders']` keeps working.
- **`orders.vendors`** was an array of vendor ids on the order, which the seller app queried with
  `arrayContains`. It is now `order_items.vendor_id`. The same view rebuilds `vendors` as a text
  array, and `my_vendor_orders` is the seller's list.

Two other shape decisions:

- **Prices and stock stay text** (`p_price`, `p_quantity`). The app has always written them as text
  and reads them through tolerant helpers; the catalogue already has both numeric and text shapes.
  Two generated columns, `price_value` and `stock_value`, parse them for anything that needs
  arithmetic or sorting, so no screen has to change to sort by price.
- **`chats.users`** was a map of the two participants, and the rules read it to decide who may read
  a message. It is a `chat_members` table now, and the map is still stored on the row for the
  screens that read it.

## 2. `firestore.rules`, rule by rule

Every rule in the file, and where it went. `0002_rls.sql` quotes each rule above its policy.

| Rule in `firestore.rules` | Here |
| --- | --- |
| `users` read / create / update if `isSelf(uid)` | `profiles_read`, `profiles_insert`, `profiles_update`, all `id = auth.uid()` |
| `users` delete: false | no delete policy |
| `users` `noPassword()` | nothing to enforce: there is no password column; passwords live in `auth.users`, hashed |
| `vendors` same four | `vendors_read`, `vendors_insert`, `vendors_update`, no delete |
| `products` read: true | `products_read using (true)` |
| `products` create: `vendor_id == me()` | `products_insert with check (vendor_id = auth.uid())` |
| `products` update: owner, or `p_wishlist` only | `products_update` (signed in) + `products_guard_update()` trigger |
| `products` delete: owner | `products_delete using (vendor_id = auth.uid())` |
| `cart` read / update / delete: `added_by == me()` | `cart_read`, `cart_update`, `cart_delete` |
| `cart` create: `added_by == me()` | `cart_insert` |
| `orders` create: `order_by == me()` | `orders_insert`, and `place_order()` for order plus items |
| `orders` read: `order_by == me() or me in vendors` | `orders_read`, the second half as an `exists` over `order_items` |
| `orders` update: vendor, four fields only | `orders_update` (vendor) + `orders_guard_update()` trigger |
| `orders` delete: false | no delete policy |
| `reviews` read: true | `reviews_read using (true)` |
| `reviews` create: own, rating 1..5, comment <= 500, id shape | `reviews_insert`, all five checks |
| `reviews` update: own, rating/comment/updated_on only | `reviews_update` (owner, values) + `reviews_guard_update()` trigger |
| `reviews` delete: false | no delete policy |
| `chats` read / update: `fromId == me() or toId == me()` | `chats_read`, `chats_update`, plus membership |
| `chats` create: `fromId == me() && me in users` | `chats_insert` + `chats_add_members()` trigger; `open_chat()` for the app |
| `chats` delete: false | no delete policy |
| `messages` read / create: `me in chat.users` | `messages_read`, `messages_insert` through `is_chat_member()` |
| `messages` update / delete: false | no policy |

### Where the two cannot be made identical

1. **Field allowlists become triggers.** Firestore compares old and new and asks whether the changed
   keys are within a set. A policy sees one row, not the difference between two, so `products`,
   `orders` and `reviews` enforce their field lists in `before update` triggers instead. The effect
   is the same refusal, but it arrives as a raised exception rather than `permission-denied`, and
   the trigger names the field it refused.

2. **A refused write is now a zero-row update.** This is the one that will bite. In Firestore an
   update the rules forbid fails loudly. In Postgres, row level security filters the row out and the
   statement succeeds having touched nothing. Every write in both apps must check how many rows came
   back (`select(...)` returns the rows; a count of zero is a refusal) and show the same friendly
   message it shows today. I would treat that as part of the port, not an optional tidy-up.

3. **Chat membership moved from a map to rows.** Firestore read the parent chat document inside the
   message rule. Here `chat_members` is a table, and a policy on it that queries itself recurses, so
   membership is checked through a `security definer` helper, `is_chat_member()`.

4. **Chat creation is checked on rows, not on the payload.** Firestore required `me() in
   request.resource.data.users`, a check on what the client sent. Here the trigger adds both named
   people to `chat_members` whatever the payload says. Slightly more permissive about the payload,
   stricter about who can actually read the conversation.

5. **The conversation id is derived, so it changes once.** The app builds it from the two user ids
   (`sorted(...).join('_')`). Supabase user ids are not Firebase uids, so the imported chats are
   written under the new id. The import does this, and it is why re-running cannot open a second
   conversation per pair.

6. **Deletes that cascade.** Firestore refused deletes outright; here there is no delete policy, which
   is the same refusal. Deleting a parent row as the table owner still cascades, which is what an
   admin would expect.

Nothing else differs. `products` read stays public, `reviews` read stays public, the catalogue
renders before sign-in, and the order state machine is the same four fields.

## 3. Realtime

Decided: realtime, not polling. Both apps already behave like live screens.

`0007_realtime.sql` puts the nine tables the apps watch into the `supabase_realtime` publication and
sets `replica identity full` on each, so a change event carries the whole row. Without the second
part, an update event carries only the id, and row level security, which decides per subscriber
whether a row may be sent, has nothing to check. Realtime runs the same policies as a select, so no
separate permission model is needed. The migration is idempotent: running it twice logs "already
watched" and changes nothing.

Watched: `profiles`, `vendors`, `products`, `cart`, `orders`, `order_items`, `reviews`, `chats`,
`messages`. The views are not broadcast (views never are), so a screen reading `orders_with_items`
watches `orders` and `order_items` and re-reads the view when either changes.

**Free-plan limits that matter** (supabase.com/docs/guides/realtime/limits and /pricing, read
today):

| Limit | Free | What it means here |
| --- | --- | --- |
| Concurrent connections | 200 | one per open app; a demo catalogue will not come close |
| Messages per second | 100 | one change fans out to each watcher; a demo will not come close |
| Channel joins per second | 100 | one per screen open; fine |
| Channels per connection | 100 | we use one per watched table, nine at most |
| Database | 500 MB | the catalogue is text; the photos are not in it |
| File storage | 1 GB | the images move here; the dry run will report bytes |
| Egress | 5 GB / month | catalogue reads and images; watch it if photos are large |
| Auth users (MAU) | 50,000 | irrelevant at demo scale |
| Projects | 2 active | why the new project needs one of his slots freed |
| Idle | pauses after 1 week of inactivity | a paused project needs a click to wake |

None of these are a risk at demo scale. The two that could bite are the 1 GB of storage if the
base64 photos turn out large (the dry run answers that before anything moves) and the project
pausing after a week of no traffic, which is worth knowing before handing him a link.

## 4. Images

Today every image is a base64 data URI inside the document, written in three places:

- `seller_app/lib/services/image_store.dart`: `encodeProductImage()` and `shrinkDataUri()`
- `eMart_App/lib/services/image_helper.dart`: `encodeProfileImage()`

Reading already copes with both shapes: `productImageUrl()`, `productImage()` and `avatarImage()` in
`image_helper.dart` accept a data URI or a URL.

The plan, in order:

1. Two public buckets, `product-images` and `profile-images` (`0005_storage.sql`). Public read, so
   the catalogue still renders before sign-in. Write only under your own folder:
   `products/<product id>/…`, `profiles/<user id>/…`.
2. Change those three functions to upload the bytes and return the public URL instead of a data URI.
   The return type is already `Future<String?>`, so no screen changes; they keep returning a string
   that `productImageUrl()` understands.
3. The import moves every existing data URI in `products.p_imgs`, `profiles.image_url`,
   `vendors.image_url` and `cart.img` to Storage, addressed by the hash of the bytes so the same
   photo in twenty rows is uploaded once. The original base64 stays in `products.legacy_p_imgs`, so
   nothing is lost if an upload looks wrong.
4. Order line items keep the URL they copied from the product. `order_items.img` accepts either
   shape, so old rows still render.

Sizes are the unknown: the dry run reports bytes before anything moves. Supabase's free tier has
1 GB of storage, and the images are already small because `shrinkDataUri()` resizes before encoding.

## 5. The import

`import/import.mjs`, described in `import/README.md`. Reads Firestore with the Admin SDK, writes with
the service role key.

- **Idempotent.** Upserts on the original id, the uid translation in `legacy_users`, images addressed
  by content hash. A second run lands on the same rows.
- **Order:** profiles and vendors (which create the auth accounts), then products, cart, orders and
  items, reviews, chats and messages.
- **Accounts:** every Firebase user becomes a Supabase user with a new id, recorded in
  `legacy_users`. One person can be both a shopper and a vendor: they get one account with a
  `profiles` row and a `vendors` row, which is exactly what the two Firestore documents were.
- **Cannot carry:** Firebase password hashes. People set a password through "forgot password" in the
  app. Anything outside these collections is not imported.
- **Reports everything it did not map** into `import-report.json`, per collection.

## 6. What was tested

`tests/rls_test.sql` runs the whole thing on a local Postgres: the migrations, then fixtures, then
one assertion per rule, all inside a transaction that is rolled back. Current result: **all checks
pass**, including

- a vendor cannot rewrite the order code, a shopper cannot move an order (zero rows touched);
- a shopper cannot rename a product, but may change their own `p_wishlist` entry;
- a review id must be `product_id_uid`, and a review cannot be moved to another product;
- the conversation preview follows the newest message;
- a stranger sees the catalogue and nothing else;
- only a real vendor can create a product;
- `orders_with_items` rebuilds `orders[]` and `vendors[]`;
- `place_order()` writes the order and its line items together, and the vendor sees it;
- `open_chat()` called twice makes one conversation with two members.

`tests/run-local.sh` documents the `initdb` route; in this workspace `initdb` is not on the path, so
the suite was run with a bundled Postgres 16 through `pgserver`. On a machine with the Postgres
server package installed, `tests/run-local.sh` is the entry point.

## 7. Risks

- **Realtime.** As above: the largest app change, and it needs the publication configured per table.
- **Silent zero-row writes.** Every update and delete has to check its row count. Easy to miss, and
  a missed one looks like a button that does nothing.
- **Atomic writes.** `place_order()` and `open_chat()` replace Firestore's single-document writes.
  If the app keeps writing the order and the items separately, a vendor can briefly see an order with
  no items, because their read policy goes through `order_items`.
- **The catalogue's text prices.** Sorting and filtering by price should use `price_value`, not the
  text column, or "90" sorts above "100".
- **Free tier limits.** 500 MB database, 1 GB storage, and a limit on realtime connections. Fine for
  a demo catalogue; worth measuring before anyone real signs up.
- **Two auth systems during the switch.** While both apps run on Firestore, a new sign-up exists only
  in Firebase. Re-run the import right before cutting over, or accept that accounts made in between
  are missing.
- **The security rules in Firebase stay live** until they are deployed closed, so nothing is lost by
  keeping them as they are during the transition.

## 8. The write helper

A refused write in Firestore throws. A refused write in Postgres touches zero rows and succeeds.
That difference is the most dangerous part of this port: a button that silently does nothing is worse
than one that shows an error, and nothing in either app checks today, because it never had to.

So: one helper, and every write goes through it.

```dart
// services/write_guard.dart, one per app (same code, different import path)
Future<void> guardedWrite(Future<dynamic> Function() write) async {
  // runs the write, counts the rows it returned, and
  //  - returns quietly when at least one row changed
  //  - throws a DataRefused exception when none did
}
```

- **Counting rows.** Every write asks for the rows back (`select()`), so a refusal arrives as an
  empty list rather than an error. `guardedWrite` treats zero rows as a refusal.
- **The sentence on the screen** comes from the existing `friendlyDataError()` in
  `lib/services/data_errors.dart`, which already returns the app's language through `tr()`:
  "You do not have access to this. Sign in again." for a refusal, the offline sentence for a
  network failure, and the raw text only to the log. No new copy, no new translation keys.
- **Where it goes.** Every write in both apps, 29 call sites:

  buyer (`eMart_App/lib`): `controllers/product_controller.dart` (cart add, two product writes),
  `controllers/cart_controller.dart` (order, cart delete), `controllers/profile_controller.dart`
  (three profile writes), `controllers/chat_controller.dart` (open chat, chat update, message),
  `controllers/review_controller.dart`, `controllers/auth_controller.dart`,
  `views/home_screen/homeScreen.dart` (wishlist toggle),
  `views/wishlist_screen/wishlist_screen.dart` (wishlist remove),
  `services/firestore_services.dart` (cart delete).

  seller (`seller_app/lib`): `controllers/products_controller.dart` (five writes),
  `controllers/profile_controller.dart` (four), `controllers/auth_controller.dart`,
  `views/messages_screen/chat_screen.dart` (chat update, message).

- **Order and chat writes** call `place_order()` and `open_chat()` instead, and those cannot
  half-succeed, so they go through the same helper for the error sentence, not for the count.

## 9. Open questions

Settled: the migrations live in `eMart_App/supabase/` on a branch, not on `main`; realtime rather
than polling; imported accounts set their passwords through "forgot password" in the app, no invite
emails; the seller repo is untouched until its turn.

Still open:

1. **The Supabase project.** Both free slots are in use and he is choosing which to pause. The
   migrations and the import both wait on the URL and keys, and the service role key must not come
   through chat.
2. **The write helper's timing.** It is app-side code, and the instruction is also that no app code
   starts until the project exists and the migrations are applied. The helper needs the `supabase`
   package in each app's `pubspec.yaml` to compile, which is itself an app change. My reading is
   that it lands with the port, first thing, before any screen is converted; say if it should go in
   ahead of the project instead.
3. **The import dry run** reports bytes for the photos before anything moves. If they exceed the
   1 GB of free storage, the answer is to re-encode the photos smaller, not to buy storage.
