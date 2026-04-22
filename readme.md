# EcoSort

EcoSort is a waste-segregation focused project with:
- a Flutter mobile app (`ecosort-app`)
- a Node.js/Express backend (`ecosort-backend`)

The goal is to help users identify waste categories from images, follow local disposal rules, and manage pickup-related actions in one place.

## What the project does

- Scans item photos and classifies them into waste categories
- Supports policy-aware guidance and pickup scheduling workflows
- Includes Firebase-powered app features such as auth and data storage
- Provides a backend classification endpoint (`POST /classify`) for AI-assisted classification

## Tech stack

- **Frontend/mobile:** Flutter (Dart)
- **Backend API:** Node.js + Express
- **Data/Auth:** Firebase (Auth + Firestore)
- **ML/AI:** On-device model assets + backend AI classification flow

## Project structure

```text
EcoSort/
  ecosort-app/       # Flutter mobile app
  ecosort-backend/   # Express backend API
```

## Local setup

### 1) Backend

```bash
cd ecosort-backend
npm install
cp .env.example .env
npm run dev
```

Required environment variables are documented in `ecosort-backend/.env.example`.

### 2) Flutter app

```bash
cd ecosort-app
flutter pub get
flutterfire configure
flutter run
```

The generated `ecosort-app/lib/firebase_options.dart` file is intentionally ignored from git to avoid publishing project-specific Firebase credentials/config.

## Notes for GitHub

- Private/internal docs are excluded from version control (`checklist.md`, `EcoSort_Full_Report.md`)
- Environment files are ignored by default, while `*.env.example` files stay trackable
- FlutterFire generated file (`ecosort-app/lib/firebase_options.dart`) is ignored
- Build artifacts and dependency folders are ignored for a cleaner repo
