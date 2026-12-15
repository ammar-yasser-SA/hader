<p align="center">
  <img src="assets/logo/hader-tile-gradient.svg" width="112" alt="Hader logo" />
</p>

<h1 align="center">Hader · حاضر</h1>

<p align="center">
  <b>Be there. Check in.</b><br/>
  GPS-geofenced employee attendance for Android, with an admin console, built with Flutter and Firebase.
</p>

<p align="center">
  <a href="https://github.com/ammar-yasser-SA/hader/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/ammar-yasser-SA/hader/actions/workflows/ci.yml/badge.svg" /></a>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-Dart%203.10-02569B?logo=flutter&logoColor=white" />
  <img alt="Firebase" src="https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore%20%7C%20App%20Check-FFCA28?logo=firebase&logoColor=black" />
  <img alt="Platform" src="https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white" />
  <img alt="Languages" src="https://img.shields.io/badge/i18n-English%20%7C%20Arabic%20(RTL)-1D4ED8" />
  <img alt="License" src="https://img.shields.io/badge/license-MIT-blue" />
</p>

<p align="center">
  <img src="docs/screenshots/01_splash.png" width="200" alt="Splash screen" />
  <img src="docs/screenshots/04_home.png" width="200" alt="Employee home after check-in" />
  <img src="docs/screenshots/07_home_dark_ar.png" width="200" alt="Home in Arabic, dark mode" />
  <img src="docs/screenshots/09_admin_team.png" width="200" alt="Admin team with logout codes" />
</p>

---

*Hader* (حاضر) is Arabic for "present", the word you answer at roll call. The logo is a person with a presence dot. Employees can only check in when their phone is physically inside the office area, and the backend makes sure nobody can check in for a friend.

## Why

Paper sheets and shared check-in tablets make "buddy punching" easy: one person checks in for an absent colleague. Hader makes that hard at three layers:

1. **Location.** Check-in is allowed only within the office radius (geofence). Mock GPS is rejected.
2. **Device.** Each account is locked to one phone on first sign-in. The phone keeps a secret that never appears in readable data (only its SHA-256 is stored), and every check-in must prove it to the database rules. Backups and phone-to-phone transfer of app data are disabled, so the secret can't be copied to another phone.
3. **Session.** Logging out needs an 8-digit code that only the admin can see, different for every employee and rotated every 5 hours. You can't log out of your account and hand the phone to a friend.

## Features

**Employee**
- GPS geofenced check-in and check-out, with server timestamps (the phone clock can't fake the time)
- Live shift timer, daily break with a reminder notification, today's timeline
- Monthly record: present / absent / late, per-day history, month picker
- Sick-leave requests, with a notification when the admin accepts or rejects
- Forced password change on first sign-in, and change password from Profile
- "Forgot password?" sends a request to the admin instead of emailing anyone directly

**Admin console**
- Today: who is in, late, or absent, with distance from the office
- Leave requests: accept or reject
- Team: add or remove employees, see each employee's logout code with a countdown, reset a lost phone
- Password resets: approve a request, and Firebase emails the reset link to the account owner
- Office area: set the office location and radius from the admin's own position
- Work rules: late cutoff, weekend days, break time, shift length (used by every stat in the app)
- Monthly report: export present / absent / late per employee as CSV (opens in Excel, Arabic names included) through the share sheet

**Quality**
- English and Arabic with full right-to-left layout, light and dark themes
- One design token system (`AppColors` theme extension); no hard-coded colors in widgets
- Laid out for small 360 dp phones; status is never shown by color alone
- Golden tests for buttons, badges, error fields and hero in both themes

## Screenshots

| Welcome | Sign in | Home | Leave |
|---|---|---|---|
| <img src="docs/screenshots/02_welcome.png" width="190" /> | <img src="docs/screenshots/03_login.png" width="190" /> | <img src="docs/screenshots/04_home.png" width="190" /> | <img src="docs/screenshots/05_leaves.png" width="190" /> |

| Profile | Arabic + dark | Logout code | Admin today |
|---|---|---|---|
| <img src="docs/screenshots/06_profile.png" width="190" /> | <img src="docs/screenshots/07_home_dark_ar.png" width="190" /> | <img src="docs/screenshots/08_logout_code.png" width="190" /> | <img src="docs/screenshots/10_admin_today.png" width="190" /> |

| Admin team | Work rules |
|---|---|
| <img src="docs/screenshots/09_admin_team.png" width="190" /> | <img src="docs/screenshots/11_admin_rules.png" width="190" /> |

## Tech stack

| Area | Choice |
|---|---|
| App | Flutter (Dart 3.10), Material 3, `ChangeNotifier` + `setState` |
| Backend | Firebase Authentication (email/password), Cloud Firestore, App Check (Play Integrity) |
| Security | `firestore.rules` (server-side validation of every write), tested by a live attack script |
| Device | `geolocator`, `flutter_local_notifications`, `shared_preferences`, `share_plus` |
| Fonts | Inter + IBM Plex Sans Arabic, bundled (SIL OFL) |

## Architecture

```
lib/
├── core/
│   ├── data/admin_store.dart      # Single data layer: auth, Firestore streams, all writes
│   ├── services/                  # Location (geofence), notifications
│   ├── localization/              # AppStrings (EN/AR), formatting, language controller
│   ├── theme/                     # AppColors theme extension, light/dark themes
│   ├── navigation/                # Named routes
│   ├── brand/hader_mark.dart      # Logo mark, tile and animated splash
│   └── widgets/                   # Shared UI kit
└── features/
    ├── auth/                      # Splash, welcome, login, password flows
    ├── attendance/                # Employee home, leaves, profile, month stats
    └── admin/                     # Admin console: today, requests, team, rules, report
```

```mermaid
flowchart LR
  E[Employee app] -- check-in with GPS + phone id --> R{{Firestore rules}}
  A[Admin app] -- codes, rules, approvals --> R
  R --> DB[(Firestore)]
  E -- sign in / reset link --> AU[Firebase Auth]
  A -- create employee --> AU
  DB -- live streams --> E
  DB -- live streams --> A
```

The app never trusts itself. Every write is checked by `firestore.rules`:

| Attack | Blocked by |
|---|---|
| Make yourself admin, rename yourself, edit others | Profile writes limited to two fields; admin fixed by UID |
| Check in for a past day, or edit/delete a check-in | Document id must be today; check-in time must be server time; no updates or deletes |
| Check in from another phone, or by script | The same write must include the phone secret in a write-only `deviceProofs` doc; the rules hash it and compare with the linked phone's fingerprint |
| Log out without the admin's code | The logout ticket is accepted only with the current, unexpired 8-digit code (90 million options, replaced every 5 hours) |
| Spam the admin with password resets | Requests are accepted only for current employees' emails (`employeeEmails`), one pending request each |
| Read the logout codes, other people's data, or leave requests | Admin-only collections; employees only read their own documents |
| Approve your own leave, change work rules or the office | Admin-only writes, with field validation |

`tool/security_check.js` signs in as a real test employee and runs **38 attacks and allowed actions** against the live rules.

## Getting started

### 1. Firebase (one time)

1. Create a project at https://console.firebase.google.com.
   - **Authentication → Sign-in method:** enable *Email/Password*.
   - **Firestore Database:** create a database (production mode).
2. Link the app:

   ```powershell
   firebase login
   ```

   ```powershell
   dart pub global run flutterfire_cli:flutterfire configure
   ```

   This rewrites `lib/firebase_options.dart` and `android/app/google-services.json` for your project.
3. Make the admin:
   - **Authentication → Users → Add user** with your email and password. Copy its **User UID**.
   - **Firestore → Start collection** `users` → document ID = that UID, fields: `name` (string), `role` (string), `email` (string), `isAdmin` (boolean, `true`).
   - Put the same UID in `adminUid()` at the top of `firestore.rules`.
4. Deploy the rules:

   ```powershell
   firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
   ```

### 2. Run

```powershell
flutter pub get
```

```powershell
flutter run
```

Sign in with **Admin sign in**, set the office location, and add employees. Each new employee gets a temporary password and must change it on first sign-in.

### 3. Harden (recommended)

1. **App Check:** Firebase console → **App Check** → register the Android app with **Play Integrity**. Debug builds use the debug provider: copy the debug token from the `flutter run` log into **App Check → Apps → Manage debug tokens**. When the metrics show verified requests, press **Enforce** for Firestore and Authentication.
2. **API key:** Google Cloud console → **APIs & Services → Credentials** → the Android key → *Application restrictions: Android apps* → add `com.ammaryasser.hader` and your SHA-1.

The Firebase config files in this repo hold a client API key. That key is public by design (it ships inside every APK); the data is protected by the rules, App Check and the key restriction above.

## Testing

```powershell
flutter analyze
```

```powershell
flutter test
```

Unit tests cover month stats, work-rule parsing and the geofence; golden tests cover buttons, badges, error fields and the hero in light and dark themes.

```powershell
node tool/security_check.js .
```

This runs the live attack suite. It needs a gitignored `test_accounts.local.json` with two test employees.

## Data model

| Collection | Doc ID | Fields |
|---|---|---|
| `users` | auth UID | name, role, email, isAdmin, deviceId (SHA-256 of the phone secret), mustChangePassword |
| `attendance` | `{uid}_{yyyy-MM-dd}` | uid, date, month, checkIn, lat, lng, distance, breakAt, checkOut |
| `deviceProofs` | same as attendance | uid, key (phone secret; write-only, nobody can read it) |
| `leaves` | auto | uid, employeeName, days, reason, submittedAt, status |
| `settings` | `office` | lat, lng, radiusMeters |
| `settings` | `company` | lateCutoffMinute, weekendDays, breakMinute, shiftHours |
| `logoutCodes` | auth UID | code (8 digits), expiresAt (admin only) |
| `logoutTickets` | auth UID | code, at (accepted only with the current code) |
| `resetRequests` | email | email, createdAt (only for emails in `employeeEmails`) |
| `employeeEmails` | email | uid (admin only; lets the rules check reset requests) |

## Backups

```powershell
node tool/backup.js
```

Writes `backups/firestore-YYYY-MM-DD.json` (gitignored, it contains personal data). Schedule it with Windows Task Scheduler for daily backups.

## Account cleanup

```powershell
node tool/cleanup_accounts.js
```

Lists sign-in accounts that have no employee profile (self-created accounts, or employees you removed). Add `--delete` to remove them. Accounts younger than an hour are skipped.

## Known limits

Hader runs on Firebase's free Spark plan. These need Cloud Functions (Blaze plan):

- The admin can't type a new password for someone; the reset is an email link.
- Self sign-up must stay open so the admin app can add employees. Such accounts get no access; `tool/cleanup_accounts.js` removes them, and also the Auth accounts of removed employees.
- Logout codes rotate while the admin app is open, not on a server timer.
- Leave notifications arrive only while the employee's app is running (no push to a closed app).
- No scheduled server backups (use `tool/backup.js`).

Also:

- GPS is read on the phone. Mock locations are rejected, and a check-in needs the phone's hidden secret, so faking one needs a rooted phone. Fully closing that needs App Check enforcement (app on Google Play) or a server-side location check (Blaze).
- Clearing the app's data signs out without a code, but the phone link then blocks check-in until the admin resets it.
- One company per Firebase project.

## Brand

The Hader mark is a person circle with a "presence dot", one flat color on a 96 × 96 tile. The source files are in `assets/logo/` (SVG), and the geometry, colors, sizes and splash timings are in [`docs/BRAND.md`](docs/BRAND.md). The Android 8+ launcher icon is a vector adaptive icon, with a monochrome layer for themed icons. `tool/render_icon_test.dart` renders the PNG icons for older Android, iOS and the Play Store from the same painter.

## Project history

`docs/design/` holds screenshots from an earlier iteration of this app, when it was called *PG Sign*.

## License

[MIT](LICENSE) © 2026 Ammar Yasser
