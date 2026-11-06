# Staging smoke test (manual)

Run this on a real Android or iOS phone (or an emulator with a camera) against
**staging only**. Never point a test build at production.

Use only staging test accounts. Do not write passwords, codes or tokens into
this file, a ticket, a commit or a chat.

## 1. Build for staging

```bash
flutter run --release \
  --dart-define=OSBRONT_API_BASE_URL=https://osbront-staging-backend.onrender.com \
  --dart-define=OSBRONT_STAGING=true
```

A staging build without `OSBRONT_API_BASE_URL`, or pointed at production, stops
at start-up on purpose. A non-https address also stops it.

Staging is a free Render service. The first request after it has been idle can
take 30 to 60 seconds. Loading screens should show skeletons and, after about
6 seconds, "Waking things up… this can take a moment." They should never show
an error just because the server is slow to wake.

## 2. Sign-in screen

- [ ] A small amber **Staging** badge shows at the top right of the sign-in screen.
- [ ] Sign in with a staging patient test account. The first attempt may be slow
      (server waking up); the button shows its own spinner, nothing else spins.
- [ ] A wrong password gives a plain message and no crash.

## 3. Forgot password

No email domain is set up yet, so **no code will arrive**. Check only the screen.

- [ ] "Forgot password?" opens the request screen.
- [ ] Submitting a staging test email shows "If an account exists for <email>, a code is on its way."
      (it must not reveal whether the account exists).
- [ ] Submitting several times quickly shows "Too many attempts. Please try again later.", not
      an error page.
- [ ] The reset-code screen opens and validates its fields. Do not expect a code.

## 4. Pharmacist sign-up with a real photo upload

Use made-up test details, not a real person's.

- [ ] Start pharmacist sign-up and reach a document step (for example
      National Identity / KYC).
- [ ] Tap a document field. A sheet offers **Take a photo**, **Choose from
      photos** and **Choose a PDF** (the profile photo field offers no PDF).
- [ ] **Take a photo** of a blank sheet of paper.
  - Android: the system camera opens. No permission prompt for storage.
  - iOS: the camera permission prompt shows the OSBRONT sentence about
    verifying the pharmacy or rider application.
- [ ] The field shows "Uploading..." and then a neutral name such as
      `government_id-<number>.jpg`, not the phone's file name.
- [ ] **Choose from photos**: the system photo picker opens (Android 13+: the
      Photo Picker; no "allow access to all photos" prompt).
- [ ] **Choose a PDF** under 5 MB uploads. A PDF over 5 MB shows "That file is
      too large. The limit is 5 MB."
- [ ] Deny the camera permission (iOS) and try again: a plain message explains
      it can be allowed in settings. No crash.
- [ ] Cancel the camera and the picker: nothing changes, no error.
- [ ] Complete and submit. The application is accepted (or shows the server's
      own validation message). In the backend, the stored document references
      are real upload references, never `mock-upload://`.

## 5. Patient home

- [ ] Sign in as the staging patient. Home loads with skeletons, then content.
- [ ] Pull to refresh works. No spinner outside buttons.

## 6. Payment (only once real checkout is wired)

Today the shop still uses the mock catalog and checkout (see the note below),
so do not judge payment on staging yet. Once real checkout is connected:

- [ ] Pay now opens Paystack in the **system browser**, not inside the app.
- [ ] With no browser available, a plain "could not open the payment page"
      message shows and Pay can be tapped again.

## Known gaps found by the read-only API check (2026-11-06)

- `/contracts/current` and `/contracts/{id}/sign` are not on staging, so
  contract signing cannot be tested there.
- `OrderResponse` on staging has no `delivery_code`; the app reads it as
  optional, so the code simply never shows.
- The shop's catalog and checkout default to mocks, so the order flow on
  staging does not reach the real `/catalog`, `/orders/checkout` or
  `/payments/.../initialize` endpoints yet.
