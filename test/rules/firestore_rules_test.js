const fs = require('fs');
const { initializeTestEnvironment } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, deleteDoc, addDoc, collection } = require('firebase/firestore');

const RULES = fs.readFileSync(require('path').join(__dirname, '../../firestore.rules'), 'utf8');
const [host, port] = (process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8085').split(':');

let pass = 0, fail = 0;
const failures = [];

async function check(label, p, shouldAllow) {
  let allowed;
  try { await p; allowed = true; } catch (e) { allowed = false; }
  const ok = allowed === shouldAllow;
  if (ok) { pass++; console.log(`  ok   ${shouldAllow ? 'ALLOW' : 'DENY '}  ${label}`); }
  else { fail++; failures.push(label); console.log(`  FAIL expected ${shouldAllow ? 'ALLOW' : 'DENY'} got ${allowed ? 'ALLOW' : 'DENY'}: ${label}`); }
}

(async () => {
  const env = await initializeTestEnvironment({
    projectId: 'demo-emart',
    firestore: { rules: RULES, host, port: Number(port) },
  });

  // seed with rules bypassed
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users', 'A'), { name: 'A', email: 'a@x', id: 'A' });
    await setDoc(doc(db, 'users', 'B'), { name: 'B', email: 'b@x', id: 'B' });
    await setDoc(doc(db, 'vendors', 'V'), { vendor_name: 'V shop', email: 'v@x', id: 'V' });
    await setDoc(doc(db, 'products', 'pV'), {
      p_name: 'Item', vendor_id: 'V', p_wishlist: [], p_imgs: [], p_colors: [1], p_price: '100',
    });
    await setDoc(doc(db, 'orders', 'oA'), {
      order_by: 'A', vendors: ['V'], total_amount: 100, order_confirmed: false,
      order_on_delivery: false, order_delivered: false, payment_status: 'unpaid',
    });
    await setDoc(doc(db, 'cart', 'cA'), { added_by: 'A', title: 'x' });
    await setDoc(doc(db, 'chats', 'chAV'), { users: { A: null, V: null }, toId: '', fromId: '' });
  });

  const anon = env.unauthenticatedContext().firestore();
  const A = env.authenticatedContext('A').firestore();
  const B = env.authenticatedContext('B').firestore();
  const V = env.authenticatedContext('V').firestore();
  const U = env.authenticatedContext('U').firestore();

  console.log('\nAnonymous:');
  await check('read products', getDoc(doc(anon, 'products', 'pV')), false);
  await check('read orders', getDoc(doc(anon, 'orders', 'oA')), false);
  await check('read users', getDoc(doc(anon, 'users', 'A')), false);
  await check('create product', setDoc(doc(anon, 'products', 'pX'), { vendor_id: 'X' }), false);

  console.log('\nShopper A:');
  await check('read own profile', getDoc(doc(A, 'users', 'A')), true);
  await check('read B profile', getDoc(doc(A, 'users', 'B')), false);
  await check('write own profile', updateDoc(doc(A, 'users', 'A'), { name: 'A2' }), true);
  await check('write B profile', updateDoc(doc(A, 'users', 'B'), { name: 'hacked' }), false);
  await check('profile with password field', setDoc(doc(A, 'users', 'A'), { name: 'A', password: 'secret' }), false);
  await check('read catalogue', getDoc(doc(A, 'products', 'pV')), true);
  await check('add to wishlist (p_wishlist only)', updateDoc(doc(A, 'products', 'pV'), { p_wishlist: ['A'] }), true);
  await check('edit product name', updateDoc(doc(A, 'products', 'pV'), { p_name: 'stolen' }), false);
  await check('create product as vendor', setDoc(doc(A, 'products', 'pA'), { vendor_id: 'A', p_name: 'mine' }), true);
  await check('create product for someone else', setDoc(doc(A, 'products', 'pA2'), { vendor_id: 'B' }), false);
  await check('read own order', getDoc(doc(A, 'orders', 'oA')), true);
  await check('read order of B', getDoc(doc(A, 'orders', 'oB')), false);
  await check('place order as self', setDoc(doc(A, 'orders', 'oA2'), { order_by: 'A', vendors: ['V'] }), true);
  await check('place order as B', setDoc(doc(A, 'orders', 'oA3'), { order_by: 'B', vendors: ['V'] }), false);
  await check('edit own order total', updateDoc(doc(A, 'orders', 'oA'), { total_amount: 1 }), false);
  await check('read own cart', getDoc(doc(A, 'cart', 'cA')), true);
  await check('create cart as B', setDoc(doc(A, 'cart', 'cX'), { added_by: 'B' }), false);
  await check('delete own cart item', deleteDoc(doc(A, 'cart', 'cA')), true);
  await check('read own chat', getDoc(doc(A, 'chats', 'chAV')), true);
  await check('send message in own chat', addDoc(collection(A, 'chats', 'chAV', 'messages'), { msg: 'hi', uid: 'A' }), true);

  console.log('\nVendor V:');
  await check('read order containing their product', getDoc(doc(V, 'orders', 'oA')), true);
  await check('confirm order', updateDoc(doc(V, 'orders', 'oA'), { order_confirmed: true }), true);
  await check('mark paid', updateDoc(doc(V, 'orders', 'oA'), { payment_status: 'paid' }), true);
  await check('change order total', updateDoc(doc(V, 'orders', 'oA'), { total_amount: 0 }), false);
  await check('read own vendor profile', getDoc(doc(V, 'vendors', 'V')), true);
  await check('read A profile', getDoc(doc(V, 'users', 'A')), false);
  await check('edit own product', updateDoc(doc(V, 'products', 'pV'), { p_price: '90' }), true);
  await check('delete own product', deleteDoc(doc(V, 'products', 'pV')), true);
  await check('delete A product', deleteDoc(doc(V, 'products', 'pA')), false);
  await check('read buyer chat', getDoc(doc(V, 'chats', 'chAV')), true);

  console.log('\nUnrelated user U:');
  await check('read A order', getDoc(doc(U, 'orders', 'oA')), false);
  await check('read A chat', getDoc(doc(U, 'chats', 'chAV')), false);
  await check('post in A chat', addDoc(collection(U, 'chats', 'chAV', 'messages'), { msg: 'x' }), false);
  await check('read A cart', getDoc(doc(U, 'cart', 'cA')), false);

  await env.cleanup();
  console.log(`\n${pass} passed, ${fail} failed`);
  if (fail) { console.log('failed: ' + failures.join('; ')); process.exit(1); }
})().catch((e) => { console.error('HARNESS ERROR', e.message); process.exit(2); });
