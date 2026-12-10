const fs = require('fs');
const path = require('path');
const { initializeTestEnvironment } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, getDocs, collection, query, where } = require('firebase/firestore');
const RULES = fs.readFileSync(require('path').join(__dirname, '../../firestore.rules'), 'utf8');
const [host, port] = (process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8099').split(':');

let pass = 0, fail = 0;
async function expectDenied(label, p) {
  try { await p; fail++; console.log(`  FAIL resolved, expected permission-denied  ${label}`); }
  catch (e) {
    const ok = e.code === 'permission-denied';
    ok ? pass++ : fail++;
    console.log(`  ${ok ? 'ok  ' : 'FAIL'} ${e.code || e.message}  ${label}`);
  }
}

async function expectCount(label, p, n) {
  try {
    const snap = await p;
    const ok = snap.size === n;
    ok ? pass++ : fail++;
    console.log(`  ${ok ? 'ok  ' : 'FAIL'} ${snap.size} docs (want ${n})  ${label}`);
  } catch (e) { fail++; console.log(`  FAIL threw ${e.code || e.message}  ${label}`); }
}

(async () => {
  const env = await initializeTestEnvironment({ projectId: 'demo-emart', firestore: { rules: RULES, host, port: Number(port) } });
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'orders', 'oA'), { order_by: 'A', vendors: ['V'], total_amount: 100, order_confirmed: false, order_on_delivery: false, order_delivered: false, payment_status: 'unpaid' });
    await setDoc(doc(db, 'orders', 'oB'), { order_by: 'B', vendors: ['W'], total_amount: 50, order_confirmed: false, order_on_delivery: false, order_delivered: false, payment_status: 'unpaid' });
    await setDoc(doc(db, 'cart', 'cA'), { added_by: 'A' });
    await setDoc(doc(db, 'cart', 'cB'), { added_by: 'B' });
    await setDoc(doc(db, 'chats', 'chAV'), { users: { A: null, V: null }, fromId: 'A', toId: 'V' });
    await setDoc(doc(db, 'chats', 'chBW'), { users: { B: null, W: null }, fromId: 'B', toId: 'W' });
    await setDoc(doc(db, 'products', 'pV'), { vendor_id: 'V', p_category: 'cars', p_wishlist: [] });
  });
  const A = env.authenticatedContext('A').firestore();
  const V = env.authenticatedContext('V').firestore();
  const U = env.authenticatedContext('U').firestore();

  console.log('\nShopper queries:');
  await expectCount('my orders (where order_by == A)', getDocs(query(collection(A, 'orders'), where('order_by', '==', 'A'))), 1);
  await expectCount('my cart (where added_by == A)', getDocs(query(collection(A, 'cart'), where('added_by', '==', 'A'))), 1);
  await expectCount('my chats (where fromId == A)', getDocs(query(collection(A, 'chats'), where('fromId', '==', 'A'))), 1);
  await expectCount('catalogue (where p_category == cars)', getDocs(query(collection(A, 'products'), where('p_category', '==', 'cars'))), 1);
  await expectCount('my wishlist (array-contains A)', getDocs(query(collection(A, 'products'), where('p_wishlist', 'array-contains', 'A'))), 0);

  console.log('\nVendor queries:');
  await expectCount('my orders (vendors array-contains V)', getDocs(query(collection(V, 'orders'), where('vendors', 'array-contains', 'V'))), 1);
  await expectCount('my products (vendor_id == V)', getDocs(query(collection(V, 'products'), where('vendor_id', '==', 'V'))), 1);
  await expectCount('my buyer chats (toId == V)', getDocs(query(collection(V, 'chats'), where('toId', '==', 'V'))), 1);

  console.log('\nUnrelated user queries:');
  await expectDenied('someone else orders', getDocs(query(collection(U, 'orders'), where('order_by', '==', 'A'))));
  await expectDenied('someone else cart', getDocs(query(collection(U, 'cart'), where('added_by', '==', 'A'))));
  await expectDenied('someone else chats', getDocs(query(collection(U, 'chats'), where('fromId', '==', 'A'))));
  await expectCount('catalogue still readable', getDocs(query(collection(U, 'products'), where('p_category', '==', 'cars'))), 1);

  await env.cleanup();
  console.log(`\n${pass} passed, ${fail} failed`);
  if (fail) process.exit(1);
})().catch((e) => { console.error('HARNESS ERROR', e.message); process.exit(2); });
