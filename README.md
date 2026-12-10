# Insight Demo (two Flutter projects)

| Folder | App | Purpose |
|---|---|---|
| `firebase_demo_app/` | Insight Demo (user) | Travel dashboard + hotel booking demo. Caches the user journey locally, uploads on app background/close. |
| `firebase_demo_web/` | Insight Admin | Web admin: activity grouped **user → session → events**. |

Shared Firestore collections: `analytics_logs`, `analytics_sessions`.

## User app

Bottom nav: **Home · Wishlist · My Trips · Profile**

Home tabs: **Hotels · Flight · Activity** (only Hotels is wired).

Hotel demo flow:

Search → Listing → Details → Passengers → Review → Checkout (debug success/fail) → Booking result

### Journey tracking

- Events stay in memory + SharedPreferences while the app is open.
- On background / close (and Profile → **Upload journey now**), the session is written to Firestore.
- Admin reads sessions by user, then by open→close window.

## Run

```bash
cd firebase_demo_app && flutter run
cd firebase_demo_web && flutter run -d chrome
```

Firebase project: `fir-demo-cb0de` (Anonymous Auth required).
# Firebase_Demo
