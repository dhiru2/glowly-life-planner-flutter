# Glowly — 2027 Life Planner (Flutter App)

A calm, modern **Flutter** mobile & web life planner covering all **21 life spaces** — connected directly to the **exact same live Cloud Firestore database (`glowly-planner-db`)** as the Glowly web app so edits sync seamlessly in real time across web and phone.

## Features
- **5 Simple Life Spaces** (`NavigationBar` + contextual sub-pills + All-21 slide-over drawer + Quick Search):
  - **Today**: Daily Focus, Weekly Plan (7-day pastel board + Priorities + Brain Dump), Habits & Body Metrics, Morning/Evening Routines, Notes, Journal
  - **Vision**: Interactive Freeform Chart-Paper Vision Board (drag-and-drop photos/quotes/stickers, 5 paper textures, gallery upload, Polaroid/Washi/Pin frames, size & tilt controls, 2027 Blueprint), Complex 2027 Goals (KPI steppers + milestones), Projects, Bucket List
  - **Wellness**: Challenges streak tracker, Workouts, Meals & Macros + Recipe Box, Glow & Cycle
  - **Money**: Editable Monthly Income, 2027 Freedom Savings Vault, multi-currency (`₹ / $ / € / £`), and full Transaction CRUD
  - **Life**: Travel Boarding Passes + Itinerary & Packing, Library, Learning, Household, Groceries, People & Birthday Countdowns
- **Live Cloud Sync**: Connected to `careful-coil-d3zd3` → named Firestore database `glowly-planner-db` with Google Sign-In, strict schema validation matching `firestore.rules`, serialized writes, and pull-to-refresh.
- **3 Calm Studio Themes**: Warm Blush, Ivory Linen, and Midnight Ink + English / Hinglish toggle.

## Run Locally
```bash
flutter pub get
flutter run
```

## Build Android APK
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

> **Note for Google Sign-In on a physical Android phone**:
> Register your Android debug/release SHA-1 fingerprint on Firebase Android App `1:266777974217:android:9521992e220f9e61e80418` (`com.glowly.lifeplanner`) in Firebase Console → Project Settings → Your Apps → Add fingerprint, then re-download `android/app/google-services.json`.
