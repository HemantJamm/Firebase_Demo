# Insight Admin (web)

Flutter web admin: activity list grouped per user.

Firebase project: `fir-demo-cb0de` (already configured).

```bash
flutter pub get
flutter run -d chrome
```

Config file:

- `lib/firebase_options.dart`

Enable **Anonymous** sign-in if the dashboard cannot read Firestore:

https://console.firebase.google.com/project/fir-demo-cb0de/authentication/providers
