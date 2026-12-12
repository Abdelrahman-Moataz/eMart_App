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
over: 53 assertions, 0 failures (see `test/rules/`). Once deployed, an
unauthenticated read of `/products`, `/orders` or `/users` must be refused. The seller app (`seller_app`) talks to the same database and
is covered by the same rules.

Two follow-ups that the rules cannot do for you:

1. No document carries a plain-text `password` field any more, and the app no
   longer writes one: the change-password screen re-authenticates with Firebase
   Auth and writes only the name and photo. Passwords live in the vault, never
   in this repository.
2. `android/app/google-services.json` is committed to this repository. The key
   in it should be restricted in Google Cloud (APIs & Services > Credentials)
   to this app's package name and signing certificate.

## Download the app

The Android APK is built from `main` by GitHub Actions on every push and attached to the `apk-latest` release:

https://github.com/Abdelrahman-Moataz/eMart_App/releases/download/apk-latest/ordbek-buyer.apk

It is signed with the release key held in the `ORDBEK_KEYSTORE_B64` repository secret, so every build carries the same certificate and installs over the previous one. Without that secret the workflow still builds, but on a debug key made fresh on the build machine, and that APK will not install over an older one. The app opens in Arabic with an English toggle in the profile screen, and checkout is cash on delivery only.

## Demo accounts

- Shopper: `buyer@shopdemo.app` - password in the vault entry "Shop Demo buyer
  (buyer@shopdemo.app)". Never quote it here.
- Vendor: `seller@shopdemo.app` - vault entry "Shop Demo seller
  (seller@shopdemo.app)".
- QA: `qa.shopper@shopdemo.app` - a separate shopper account used by automated
  checks, with two orders of its own.
