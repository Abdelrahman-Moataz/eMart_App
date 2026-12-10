# Firestore rules test

53 assertions against `firestore.rules`, run on the Firestore emulator.
`firestore_rules_test.js` checks document reads and writes (41); 
`firestore_query_test.js` checks the list queries the two apps actually run
(12), because a rule that works for a document read can still reject a query.

Covers the cases that matter: anonymous access denied, a shopper reading only
their own profile, cart, orders and chats, a vendor touching only their own
products and the status fields of orders that contain them, no document
carrying a password.

Run it before deploying rules:

    mkdir -p /tmp/rules && cd /tmp/rules
    npm init -y && npm i firebase-tools @firebase/rules-unit-testing firebase
    cat > firebase.json <<'JSON'
    { "emulators": { "firestore": { "host": "127.0.0.1", "port": 8099 }, "ui": { "enabled": false } } }
    JSON
    cd <repo> && /tmp/rules/node_modules/.bin/firebase emulators:exec \
      --only firestore --project demo-emart \
      --config /tmp/rules/firebase.json \
      "node test/rules/firestore_rules_test.js"
    # and the query suite
    /tmp/rules/node_modules/.bin/firebase emulators:exec \
      --only firestore --project demo-emart \
      --config /tmp/rules/firebase.json \
      "node test/rules/firestore_query_test.js"

Last run: 41 passed, 0 failed (documents); 12 passed, 0 failed (queries).
