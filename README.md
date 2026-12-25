# Slas Job (`slashjob`)

Modernized job discovery and recruitment management platform built with **Flutter 3**, **Material 3**, **Riverpod**, **GoRouter**, and **Firebase**.

## Architecture

Feature-first layout under `lib/`:

- `lib/app/` — Root `SlasJobApp`, `GoRouter` auth/role/onboarding guards, and Material 3 light/dark `AppTheme`.
- `lib/core/` — Firestore/schema constants, Firebase Storage & FCM services, date utilities, and shared UI components (including cross-platform `pdfx` document preview).
- `lib/features/auth/` — Splash, Login, Sign Up (Firebase Auth email verification + atomic `REGID` transactions), Password Reset, and Developer profile.
- `lib/features/profile/` — Job seeker onboarding & profile editor with photo + PDF document uploads.
- `lib/features/jobs/` — Searchable Job Feed, Opportunity Details, one-tap Apply, live Application Updates tracker, and Support/Settings (Light/Dark/System theme toggle).
- `lib/features/admin/` — Responsive Admin Dashboard (`NavigationRail` on wide screens, `NavigationBar` on mobile) with KPI overview, unified searchable/filterable Candidate Directory, Company Post CRUD, Applicant Shortlist/Reject review, and Excel `.xlsx` export.

## Setup

1. Install Flutter dependencies:
   ```bash
   flutter pub get
   ```
2. Run static analysis and tests:
   ```bash
   flutter analyze
   flutter test
   ```
3. (Optional) Deploy updated Cloud Functions (`functions/index.js` uses `sendEachForMulticast`):
   ```bash
   cd functions && npm install && firebase deploy --only functions
   ```

> **Security Note:** Ensure any legacy service account JSON files (such as `assets/slash_j0b_service_account_key.json`) are removed from version control and rotated in Google Cloud IAM.
