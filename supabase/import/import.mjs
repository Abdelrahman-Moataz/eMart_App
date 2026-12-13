#!/usr/bin/env node
// Firestore -> Supabase import for Ordbek.
//
// Reads the seven collections the two apps actually use (users, vendors,
// products, cart, orders, reviews, chats + chats/{id}/messages), keeps every
// document id as the primary key, and can be run again at any time: every
// write is an upsert keyed on the original id, and the Firebase uid ->
// Supabase user translation is stored in public.legacy_users, so a second run
// lands on the same rows instead of making new ones.
//
// What it cannot carry: Firebase password hashes. Every imported account is
// created without a password and has to set one through "forgot password" in
// the app. Firebase custom claims and anything stored outside the collections
// below are not imported.
//
// Usage:
//   npm install
//   FIREBASE_KEY_FILE=/path/service-account.json \
//   SUPABASE_URL=https://xxxx.supabase.co \
//   SUPABASE_SERVICE_ROLE_KEY=... \
//   node import.mjs --dry-run          # count and check, write nothing
//   node import.mjs                    # import
//   node import.mjs --only=products    # one collection
//
// The service role key bypasses row level security, which is what an import
// needs; it must never be put in either app.

import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { createClient } from '@supabase/supabase-js';

// ---------------------------------------------------------------- options --
const argv = process.argv.slice(2);
const DRY_RUN = argv.includes('--dry-run');
const ONLY = (argv.find((a) => a.startsWith('--only=')) || '').slice('--only='.length);
const PAGE = 200;

function env(name, fallback) {
  const v = process.env[name] || fallback;
  if (!v) throw new Error(`missing ${name}`);
  return v;
}

const BUCKET_PRODUCTS = process.env.SUPABASE_BUCKET_PRODUCTS || 'product-images';
const BUCKET_PROFILES = process.env.SUPABASE_BUCKET_PROFILES || 'profile-images';

// ------------------------------------------------------------------- setup --
const firebaseApp = initializeApp({
  credential: cert(JSON.parse(readFileSync(env('FIREBASE_KEY_FILE'), 'utf8'))),
});
const db = getFirestore(firebaseApp);

const supabase = createClient(
  env('SUPABASE_URL'),
  env('SUPABASE_SERVICE_ROLE_KEY'),
  { auth: { persistSession: false, autoRefreshToken: false } },
);

const report = {
  started_at: new Date().toISOString(),
  dry_run: DRY_RUN,
  collections: {},
  storage: { uploads: 0, bytes: 0, reused: 0 },
  warnings: [],
  unknown_fields: {},
};
const warn = (msg) => report.warnings.push(msg);

// --------------------------------------------------------------- utilities --
const B62 = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';

// A 20-character id in the same alphabet as Firestore's, derived from a seed so
// a re-run produces the same id for the same source row (order line items).
function derivedId(seed) {
  const bytes = createHash('sha256').update(seed).digest();
  let out = '';
  for (let i = 0; i < 20; i += 1) out += B62[bytes[i] % 62];
  return out;
}

const str = (v) => (v === null || v === undefined ? '' : String(v));
const intOrNull = (v) => {
  const n = Number.parseInt(str(v).replace(/[^0-9-]/g, ''), 10);
  return Number.isFinite(n) ? n : null;
};

// Firestore Timestamp, {_seconds}, ISO string, Date -> ISO string or null.
function iso(v) {
  if (v === null || v === undefined) return null;
  if (typeof v === 'string') return v || null;
  if (typeof v.toDate === 'function') return v.toDate().toISOString();
  if (typeof v.seconds === 'number') return new Date(v.seconds * 1000).toISOString();
  if (typeof v._seconds === 'number') return new Date(v._seconds * 1000).toISOString();
  if (v instanceof Date) return v.toISOString();
  return null;
}

const isDataUri = (v) => typeof v === 'string' && v.startsWith('data:') && v.includes(';base64,');

function dataUriToBuffer(uri) {
  const [head, payload] = uri.split(',');
  const mime = (head.match(/^data:([^;]+)/) || [, 'application/octet-stream'])[1];
  const ext = mime.split('/')[1].replace(/[^a-z0-9]/gi, '') || 'bin';
  return { buffer: Buffer.from(payload, 'base64'), mime, ext };
}

// Same picture in twenty rows costs one upload: the path is the content hash.
async function storeDataUri(uri, bucket, prefix) {
  const { buffer, mime, ext } = dataUriToBuffer(uri);
  const hash = createHash('sha256').update(buffer).digest('hex').slice(0, 32);
  const path = `${prefix}/${hash}.${ext}`;
  const existing = await supabase.storage.from(bucket).list(prefix, { search: hash, limit: 1 });
  const already = (existing.data || []).some((f) => f.name === `${hash}.${ext}`);
  if (already) {
    report.storage.reused += 1;
  } else if (!DRY_RUN) {
    const up = await supabase.storage.from(bucket).upload(path, buffer, {
      contentType: mime,
      upsert: true,
    });
    if (up.error) throw new Error(`storage upload ${bucket}/${path}: ${up.error.message}`);
    report.storage.uploads += 1;
    report.storage.bytes += buffer.length;
  } else {
    report.storage.uploads += 1;
    report.storage.bytes += buffer.length;
  }
  return supabase.storage.from(bucket).getPublicUrl(path).data.publicUrl;
}

// Move every base64 image out of a list of image strings. Returns the list the
// app should read plus the untouched originals, for the legacy column.
async function moveImages(values, bucket, prefix) {
  const out = [];
  const originals = [];
  for (const [i, v] of (values || []).entries()) {
    if (isDataUri(v)) {
      originals.push(v);
      out.push(await storeDataUri(v, bucket, `${prefix}/${i}`));
    } else {
      out.push(str(v));
    }
  }
  return { values: out, originals };
}

// Report fields we do not map, so nothing is dropped without a line in the
// import report.
function checkUnknown(collection, doc, known) {
  const extra = Object.keys(doc).filter((k) => !known.includes(k));
  if (extra.length) {
    const bucket = (report.unknown_fields[collection] ||= {});
    for (const k of extra) bucket[k] = (bucket[k] || 0) + 1;
  }
}

async function eachDoc(collection, fn) {
  let last = null;
  let count = 0;
  for (;;) {
    let q = db.collection(collection).orderBy('__name__').limit(PAGE);
    if (last) q = q.startAfter(last);
    const snap = await q.get();
    if (snap.empty) break;
    for (const doc of snap.docs) await fn(doc.id, doc.data());
    count += snap.size;
    last = snap.docs[snap.docs.length - 1];
    if (snap.size < PAGE) break;
  }
  return count;
}

// -------------------------------------------------------- user translation --
// Firebase uid -> Supabase uuid. The mapping lives in public.legacy_users, so
// it survives re-runs and restarts.
const uidMap = new Map();

async function loadUidMap() {
  const { data, error } = await supabase
    .from('legacy_users')
    .select('firebase_uid, supabase_id');
  if (error) throw new Error(`reading legacy_users: ${error.message}`);
  for (const row of data) uidMap.set(row.firebase_uid, row.supabase_id);
}

async function mapUser(firebaseUid, email, displayName) {
  if (!firebaseUid) return null;
  const known = uidMap.get(firebaseUid);
  if (known) return known;
  if (!email) {
    warn(`user ${firebaseUid} has no email; rows pointing at it are skipped`);
    return null;
  }
  if (DRY_RUN) {
    const fake = `dry-${derivedId(firebaseUid).toLowerCase()}`;
    uidMap.set(firebaseUid, fake);
    return fake;
  }
  const created = await supabase.auth.admin.createUser({
    email,
    email_confirm: true,
    user_metadata: { firebase_uid: firebaseUid, display_name: displayName || '' },
  });
  if (created.error) throw new Error(`creating auth user ${email}: ${created.error.message}`);
  const id = created.data.user.id;
  const ins = await supabase
    .from('legacy_users')
    .insert({ firebase_uid: firebaseUid, supabase_id: id, email });
  if (ins.error) throw new Error(`recording legacy user ${firebaseUid}: ${ins.error.message}`);
  uidMap.set(firebaseUid, id);
  return id;
}

const uid = (firebaseUid) => (firebaseUid ? uidMap.get(firebaseUid) || null : null);

// --------------------------------------------------------------- upserts ----
async function upsert(table, rows, conflict) {
  if (!rows.length) return 0;
  report.collections[table] = (report.collections[table] || 0) + rows.length;
  if (DRY_RUN) return rows.length;
  const { error } = await supabase.from(table).upsert(rows, { onConflict: conflict });
  if (error) throw new Error(`${table} upsert: ${error.message}`);
  return rows.length;
}

// -------------------------------------------------------------- importers ---

// users/{uid} -> profiles, and the auth account behind it
async function importProfiles() {
  const rows = [];
  const count = await eachDoc('users', async (docId, d) => {
    const id = await mapUser(docId, str(d.email), str(d.name));
    if (!id) return;
    let imageUrl = str(d.imageUrl ?? d.image_url);
    if (isDataUri(imageUrl)) {
      imageUrl = await storeDataUri(imageUrl, BUCKET_PROFILES, `profiles/${id}`);
    }
    checkUnknown('users', d, [
      'name', 'email', 'imageUrl', 'image_url', 'cartCount', 'wishlistCount',
      'orderCount', 'createdAt', 'created_at', 'password',
    ]);
    rows.push({
      id,
      name: str(d.name),
      email: str(d.email),
      image_url: imageUrl,
      cart_count: str(d.cartCount ?? d.cart_count ?? '00'),
      wishlist_count: str(d.wishlistCount ?? d.wishlist_count ?? '00'),
      order_count: str(d.orderCount ?? d.order_count ?? '00'),
      created_at: iso(d.createdAt ?? d.created_at) || new Date().toISOString(),
    });
  });
  await upsert('profiles', rows, 'id');
  return count;
}

// vendors/{uid} -> vendors
async function importVendors() {
  const rows = [];
  const count = await eachDoc('vendors', async (docId, d) => {
    const id = await mapUser(docId, str(d.email), str(d.vendorName ?? d.vendor_name));
    if (!id) return;
    let imageUrl = str(d.imageUrl ?? d.image_url);
    if (isDataUri(imageUrl)) {
      imageUrl = await storeDataUri(imageUrl, BUCKET_PROFILES, `vendors/${id}`);
    }
    checkUnknown('vendors', d, [
      'vendorName', 'vendor_name', 'email', 'imageUrl', 'image_url', 'shopName',
      'shop_name', 'shopAddress', 'shop_address', 'shopMobile', 'shop_mobile',
      'shopWebsite', 'shop_website', 'shopDesc', 'shop_desc', 'createdAt',
      'created_at', 'password',
    ]);
    rows.push({
      id,
      vendor_name: str(d.vendorName ?? d.vendor_name),
      email: str(d.email),
      image_url: imageUrl,
      shop_name: d.shopName ?? d.shop_name ?? null,
      shop_address: d.shopAddress ?? d.shop_address ?? null,
      shop_mobile: d.shopMobile ?? d.shop_mobile ?? null,
      shop_website: d.shopWebsite ?? d.shop_website ?? null,
      shop_desc: d.shopDesc ?? d.shop_desc ?? null,
      created_at: iso(d.createdAt ?? d.created_at) || new Date().toISOString(),
    });
  });
  await upsert('vendors', rows, 'id');
  return count;
}

// products/{id} -> products
async function importProducts() {
  const rows = [];
  const count = await eachDoc('products', async (docId, d) => {
    const images = await moveImages(d.p_imgs || [], BUCKET_PRODUCTS, `products/${docId}`);
    const colors = (d.p_colors || []).map(intOrNull).filter((n) => n !== null);
    const wishlist = [];
    for (const w of d.p_wishlist || []) {
      const mapped = uid(str(w));
      if (mapped) wishlist.push(mapped);
      else warn(`product ${docId}: wishlist entry ${w} has no account; dropped`);
    }
    checkUnknown('products', d, [
      'p_name', 'p_desc', 'p_price', 'p_quantity', 'p_category', 'p_subcategory',
      'p_seller', 'p_rating', 'p_imgs', 'p_colors', 'p_wishlist', 'is_featured',
      'featured_id', 'vendor_id', 'createdAt', 'created_at',
    ]);
    rows.push({
      id: docId,
      vendor_id: uid(str(d.vendor_id)),
      p_name: str(d.p_name),
      p_desc: str(d.p_desc),
      p_price: str(d.p_price),
      p_quantity: str(d.p_quantity),
      p_category: str(d.p_category),
      p_subcategory: str(d.p_subcategory),
      p_seller: str(d.p_seller),
      p_rating: str(d.p_rating),
      p_imgs: images.values,
      p_colors: colors,
      p_wishlist: wishlist,
      is_featured: d.is_featured === true,
      featured_id: str(d.featured_id),
      legacy_p_imgs: images.originals.length ? images.originals : null,
      created_at: iso(d.createdAt ?? d.created_at) || new Date().toISOString(),
    });
  });
  await upsert('products', rows, 'id');
  return count;
}

// cart/{id} -> cart
async function importCart() {
  const rows = [];
  const count = await eachDoc('cart', async (docId, d) => {
    const addedBy = uid(str(d.added_by));
    if (!addedBy) {
      warn(`cart ${docId}: added_by ${d.added_by} has no account; skipped`);
      return;
    }
    let img = str(d.img);
    if (isDataUri(img)) img = await storeDataUri(img, BUCKET_PRODUCTS, `cart/${docId}`);
    checkUnknown('cart', d, [
      'added_by', 'vendor_id', 'title', 'img', 'seller_name', 'color', 'qty',
      'tPrice', 't_price', 'is_featured', 'createdAt', 'created_at',
    ]);
    rows.push({
      id: docId,
      added_by: addedBy,
      vendor_id: uid(str(d.vendor_id)),
      title: str(d.title),
      img,
      seller_name: str(d.seller_name),
      color: intOrNull(d.color),
      qty: intOrNull(d.qty) ?? 1,
      t_price: str(d.tPrice ?? d.t_price),
      is_featured: d.is_featured === true,
      created_at: iso(d.createdAt ?? d.created_at) || new Date().toISOString(),
    });
  });
  await upsert('cart', rows, 'id');
  return count;
}

// orders/{id} -> orders + order_items (the line items were an array field)
async function importOrders() {
  const orders = [];
  const items = [];
  const count = await eachDoc('orders', async (docId, d) => {
    const orderBy = uid(str(d.order_by));
    if (!orderBy) {
      warn(`order ${docId}: order_by ${d.order_by} has no account; skipped`);
      return;
    }
    checkUnknown('orders', d, [
      'order_code', 'order_date', 'order_by', 'order_by_name', 'order_by_email',
      'order_by_address', 'order_by_state', 'order_by_city', 'order_by_phone',
      'order_by_postalCode', 'order_by_postal_code', 'shipping_method',
      'payment_method', 'payment_status', 'order_placed', 'order_confirmed',
      'order_on_delivery', 'order_delivered', 'order_returned', 'total_amount',
      'orders', 'vendors', 'createdAt', 'created_at',
    ]);
    orders.push({
      id: docId,
      order_code: str(d.order_code),
      order_date: iso(d.order_date),
      order_by: orderBy,
      order_by_name: str(d.order_by_name),
      order_by_email: str(d.order_by_email),
      order_by_address: str(d.order_by_address),
      order_by_state: str(d.order_by_state),
      order_by_city: str(d.order_by_city),
      order_by_phone: str(d.order_by_phone),
      order_by_postalcode: str(d.order_by_postalCode ?? d.order_by_postal_code),
      shipping_method: str(d.shipping_method),
      payment_method: str(d.payment_method),
      payment_status: str(d.payment_status || 'unpaid'),
      order_placed: d.order_placed !== false,
      order_confirmed: d.order_confirmed === true,
      order_on_delivery: d.order_on_delivery === true,
      order_delivered: d.order_delivered === true,
      order_returned: d.order_returned === true,
      total_amount: str(d.total_amount),
      created_at: iso(d.createdAt ?? d.created_at) || new Date().toISOString(),
    });

    // The order carried its own vendor list; the line items carry it now, and
    // an item without a vendor_id inherits the order's only vendor.
    const orderVendors = (d.vendors || []).map((v) => uid(str(v))).filter(Boolean);
    const lines = Array.isArray(d.orders) ? d.orders : [];
    lines.forEach((line, position) => {
      let vendorId = uid(str(line.vendor_id));
      if (!vendorId && orderVendors.length === 1) vendorId = orderVendors[0];
      if (!vendorId) warn(`order ${docId} line ${position}: no vendor; item is orphaned`);
      items.push({
        id: derivedId(`${docId}:${position}`),
        order_id: docId,
        vendor_id: vendorId,
        order_by: orderBy,
        position,
        title: str(line.title),
        img: str(line.img),
        color: intOrNull(line.color),
        qty: intOrNull(line.qty) ?? 1,
        t_price: str(line.tPrice ?? line.t_price),
      });
    });
  });
  await upsert('orders', orders, 'id');
  await upsert('order_items', items, 'id');
  return count;
}

// reviews/{productId_uid} -> reviews (id kept; the uid in it is the Supabase one)
async function importReviews() {
  const rows = [];
  const count = await eachDoc('reviews', async (docId, d) => {
    const orderBy = uid(str(d.order_by));
    if (!orderBy) {
      warn(`review ${docId}: order_by ${d.order_by} has no account; skipped`);
      return;
    }
    const productId = str(d.product_id) || docId.split('_')[0];
    checkUnknown('reviews', d, [
      'product_id', 'vendor_id', 'order_by', 'name', 'rating', 'comment',
      'created_on', 'updated_on',
    ]);
    rows.push({
      id: `${productId}_${orderBy}`,
      product_id: productId,
      vendor_id: uid(str(d.vendor_id)),
      order_by: orderBy,
      name: str(d.name),
      rating: Math.min(5, Math.max(1, intOrNull(d.rating) ?? 1)),
      comment: str(d.comment).slice(0, 500),
      created_on: iso(d.created_on) || new Date().toISOString(),
      updated_on: iso(d.updated_on) || iso(d.created_on) || new Date().toISOString(),
    });
  });
  await upsert('reviews', rows, 'id');
  return count;
}

// chats/{id} + chats/{id}/messages/{id} -> chats, chat_members, messages
async function importChats() {
  const chats = [];
  const members = [];
  const messages = [];
  const count = await eachDoc('chats', async (docId, d) => {
    const fromId = uid(str(d.fromId));
    const toId = uid(str(d.toId));
    if (!fromId || !toId) {
      warn(`chat ${docId}: fromId ${d.fromId} / toId ${d.toId} unresolved; skipped`);
      return;
    }
    const users = {};
    for (const key of Object.keys(d.users || {})) {
      const mapped = uid(key);
      if (mapped) users[mapped] = null;
      else warn(`chat ${docId}: users key ${key} has no account; dropped`);
    }
    checkUnknown('chats', d, [
      'fromId', 'toId', 'friend_name', 'sender_name', 'last_msg', 'users',
      'created_on', 'createdAt', 'created_at',
    ]);
    // The conversation id is the two user ids in a fixed order, and the ids
    // change on the way over, so the id is recomputed here. The app derives the
    // same one, which is what keeps it from opening a second chat per pair.
    const chatId = [fromId, toId].sort().join('_');
    chats.push({
      id: chatId,
      from_id: fromId,
      to_id: toId,
      friend_name: str(d.friend_name),
      sender_name: str(d.sender_name),
      last_msg: str(d.last_msg),
      users,
      created_on: iso(d.created_on),
      created_at: iso(d.createdAt ?? d.created_at) || new Date().toISOString(),
    });
    // The trigger only fires on insert; an upsert of an existing chat skips it.
    for (const member of new Set([fromId, toId])) {
      members.push({ chat_id: chatId, user_id: member });
    }

    const msgs = await db
      .collection('chats').doc(docId).collection('messages')
      .orderBy('created_on')
      .get();
    for (const m of msgs.docs) {
      const md = m.data();
      const sender = uid(str(md.uid));
      if (!sender) {
        warn(`chat ${chatId} message ${m.id}: sender ${md.uid} unresolved; skipped`);
        continue;
      }
      checkUnknown('messages', md, ['msg', 'uid', 'created_on']);
      messages.push({
        id: m.id,
        chat_id: chatId,
        uid: sender,
        msg: str(md.msg),
        created_on: iso(md.created_on) || new Date().toISOString(),
      });
    }
  });
  await upsert('chats', chats, 'id');
  await upsert('chat_members', members, 'chat_id,user_id');
  await upsert('messages', messages, 'id');
  return count;
}

// ------------------------------------------------------------------- main ---
const STEPS = [
  ['profiles', importProfiles],
  ['vendors', importVendors],
  ['products', importProducts],
  ['cart', importCart],
  ['orders', importOrders],
  ['reviews', importReviews],
  ['chats', importChats],
];

async function main() {
  console.log(`${DRY_RUN ? 'DRY RUN' : 'IMPORT'} against ${process.env.SUPABASE_URL}`);
  await loadUidMap();
  console.log(`legacy_users: ${uidMap.size} known accounts`);

  for (const [name, step] of STEPS) {
    if (ONLY && ONLY !== name) continue;
    const started = Date.now();
    const docs = await step();
    console.log(
      `${name}: ${docs} documents read, ${((Date.now() - started) / 1000).toFixed(1)}s`,
    );
  }

  report.finished_at = new Date().toISOString();
  report.accounts = uidMap.size;
  const out = 'import-report.json';
  writeFileSync(out, JSON.stringify(report, null, 2));
  console.log(`\nwarnings: ${report.warnings.length}`);
  for (const w of report.warnings.slice(0, 20)) console.log(`  - ${w}`);
  if (report.warnings.length > 20) console.log(`  ... ${report.warnings.length - 20} more`);
  console.log(`storage: ${report.storage.uploads} uploads, ${report.storage.bytes} bytes`);
  console.log(`report: ${out}`);
}

main().catch((err) => {
  console.error(`failed: ${err.message}`);
  process.exitCode = 1;
});
