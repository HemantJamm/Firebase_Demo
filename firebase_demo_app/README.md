# Insight Demo (user app)

Simple Flutter demo: Home, Listing, Details, Profile.

Firebase project: `fir-demo-cb0de` (already configured).

```bash
flutter pub get
flutter run
```

Config files:

- `lib/firebase_options.dart`
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

Before live Firestore writes work, enable **Anonymous** sign-in in the Firebase console:

https://console.firebase.google.com/project/fir-demo-cb0de/authentication/providers
