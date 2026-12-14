# TelU Carwash POS — Firebase Setup & Environment Guide

This directory holds the Cloud Firestore schema, security rules, and composite indexes for **TelU Carwash POS** connected to Firebase project **`telucarwash-d3945`**.

---

## 1. Active Firebase Project (`telucarwash-d3945`)

| Alias | Firebase Project ID | Compile-time Flag | Purpose |
| :--- | :--- | :--- | :--- |
| `dev` (default) | `telucarwash-d3945` | `--dart-define=APP_ENV=dev` | Active TelU Carwash Firestore & Auth backend |
| `prod` | `telucarwash-d3945` | `--dart-define=APP_ENV=prod` | Production POS builds targeting TelU Carwash |

- Firestore `(default)` database region: **`asia-southeast2`** (Jakarta)
- Authentication: **Anonymous Auth** automatically initializes in `_bootstrapFirebase` (`lib/main.dart`) so every POS terminal satisfies `request.auth != null` security rules with zero login friction.
- Offline fallback safety: If Firebase initialization fails on unsupported targets or missing configuration, `main.dart` falls back safely to `InMemoryCarwashRepository`.

---

## 2. Deploying Rules & Indexes

From the repository root (where `firebase.json` and `.firebaserc` live):

```bash
firebase deploy --only firestore:rules,firestore:indexes --project telucarwash-d3945
```

Verify active index build status in [Firebase Console](https://console.firebase.google.com/project/telucarwash-d3945/overview).

---

## 3. Regenerating Android Credentials (`FlutterFire CLI`)

If you ever add additional platforms or regenerate keys:

```bash
flutterfire configure --project=telucarwash-d3945 --platforms=android
```
