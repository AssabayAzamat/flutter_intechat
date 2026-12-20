# InteChat

Multiplatform (web, mobile, desktop) chat, channels and events app for IT specialists, built with Flutter and Firebase.

## Run

```
flutter pub get
flutter run -d chrome
```

## Test

```
flutter test
npm ci --prefix firestore-tests
firebase emulators:exec --only firestore --project demo-intechat "npm --prefix firestore-tests test"
```

The rules tests need Java 21+.

## Deploy

Database rules and indexes (needs access to the `intechat-47c5e` Firebase project):

```
firebase deploy --only firestore,storage --project intechat-47c5e
```

Web:

```
flutter build web
vercel deploy build/web --prod
```
