# eMart_App

it is an app you can buy products through it and it will help you to understand Getx set state

## Database rules

`firestore.rules` is the access model for the shared database. It is not a
formality: before it was added, every collection in this project could be read
without signing in, including orders with customer names, phones and addresses.

Deploy it from the Firebase console (Firestore > Rules > paste > Publish) or
with the Firebase CLI:

    firebase deploy --only firestore:rules

The rules were checked against the Firestore emulator before being handed
over: 38 assertions, 0 failures (see `test/rules/`). Once deployed, an
unauthenticated read of `/products`, `/orders` or `/users` must be refused. The seller app (`seller_app`) talks to the same database and
is covered by the same rules.

Two follow-ups that the rules cannot do for you:

1. Existing documents still carry the plain-text `password` field written by
   older builds. Rules only stop new writes. Delete the field from existing
   `users` and `vendors` documents, and reset those passwords.
2. `android/app/google-services.json` is committed to this repository. The key
   in it should be restricted in Google Cloud (APIs & Services > Credentials)
   to this app's package name and signing certificate.
