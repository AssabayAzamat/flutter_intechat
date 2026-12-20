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

Database rules and indexes (needs access to the `intechat-47c5e` Firebase project):

```
firebase deploy --only firestore,storage --project intechat-47c5e
```

Web:

```
sh tool/deploy_web.sh
```

The AI advisor appears once `GEMINI_API_KEY` is set in the Vercel project's
environment variables (then redeploy).

Once Firebase Storage is enabled, let the website read files:
`gsutil cors set storage.cors.json gs://intechat-47c5e.firebasestorage.app`
