# InteChat

Multiplatform (web, mobile, desktop) chat, channels and events app for IT specialists, built with Flutter and Firebase.

## Run

```
flutter pub get
flutter run -d chrome
```

Against local emulators instead of the real project:

```
firebase emulators:start --only auth,firestore,storage --project demo-intechat
flutter run -d chrome --dart-define=USE_EMULATORS=true
```

## Test

```
flutter test
npm ci --prefix firestore-tests
firebase emulators:exec --only firestore,storage --project demo-intechat "npm --prefix firestore-tests test"
```

The rules tests need Java 21+.

## Deploy

Database rules and indexes (needs access to the `chatmat-42788` Firebase project):

```
firebase deploy --only firestore,storage --project chatmat-42788
```

Web:

```
sh tool/deploy_web.sh
```

The AI advisor appears once `ANTHROPIC_API_KEY` or `GEMINI_API_KEY` is set in the Vercel project's
environment variables (then redeploy).

Once Firebase Storage is enabled, let the website read files:
`gsutil cors set storage.cors.json gs://chatmat-42788.firebasestorage.app`

## Release signing (Android)

Create a keystore once and keep a backup: updates must be signed with it.

```
keytool -genkey -v -keystore ~/intechat.jks -keyalg RSA -keysize 2048 -validity 10000 -alias intechat
```

Then create `android/key.properties` (ignored by git):

```
storeFile=/full/path/to/intechat.jks
storePassword=...
keyAlias=intechat
keyPassword=...
```

## Layout

```
lib/core/            theme, shared widgets, media, caching, paging
lib/features/<name>/ screens; `data/` holds the Firestore code
api/                 serverless AI proxy (Vercel)
firestore-tests/     security rules tests
```
