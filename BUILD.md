# OSBRONT Mobile BUILD

## Purpose

Canonical build context for the OSBRONT Flutter mobile application. Current source code and tests remain authoritative over this document.

## Identity

- Repository: Bront888/project-aegis-mobile
- Package: project_aegis_mobile
- Framework: Flutter/Dart
- Primary branch: main
- Firebase field-testing branch: ci/firebase-field-testing
- Product: OSBRONT
- Internal codename: Project Aegis
- Tagline: Every Life Within Reach.

## Stack

- Flutter stable
- Dart SDK ^3.12.2
- Dio for HTTP
- flutter_secure_storage for sessions/tokens
- google_fonts for typography
- flutter_test and flutter_lints for quality
- flutter_launcher_icons for app icons

## Application structure

lib/main.dart starts AegisApp. lib/app/app.dart configures the Material application, themes and AuthGate.

The current source is organized around:

- app: bootstrap, authentication gate, routing, shared presentation and theme
- core: networking and secure storage
- features/auth: authentication/session domain and repositories
- features/patient: patient care, profile, pharmacy and order flows
- features/pharmacist: pharmacist dashboard, orders and review flows
- features/courier: courier experience
- features/prescription: prescription domain and repositories
- features/admin: admin-related mobile presentation
- features/guest: unauthenticated entry experience

Feature implementations generally separate presentation, domain entities/repositories and data models/repository implementations. Preserve this boundary when extending the app.

## Authentication

AuthRepositoryImpl currently integrates with:

- POST /users/login
- POST /users/register
- POST /users/register/pharmacist
- POST /users/register/courier

Authenticated sessions are persisted with SecureStorage. ApiClient uses an authentication interceptor to attach the bearer token.

Supported roles are patient, pharmacist, courier and admin. RoleDestination maps them to /patient, /pharmacist, /courier and /admin, with route guards enforcing access at the application layer.

## Networking

The current ApiClient uses Dio with the backend base URL:

https://project-aegis-backend-8b7n.onrender.com

Default connect, send and receive timeouts are 60 seconds. JSON is the default content type.

Do not introduce another networking abstraction or change the backend URL without inspecting the current deployment and consumers first.

## Current product surface

Patient: home, profile/care, orders, pharmacy interaction and medicine/order flows.

Pharmacist: home, orders, order review/detail, prescription review and processing/ready-for-delivery integration.

Courier: role routing and courier experience.

Prescription: domain/data/repository components integrated with patient/pharmacist flows.

## Brand/theme

The app uses the OSBRONT visual system. Core colors currently represented in the code include OSBRONT Blue #0B63F6, Deep Navy #071A3D, Reach Cyan #22C7F2 and Soft Cloud #F3F6FA. Preserve the canonical OSBRONT brand system when adding UI.

## Testing

Tests live under test/ and currently cover authentication repositories, AuthGate, application routing, patient flows and pharmacist flows including repositories and pages.

Typical checks:

flutter pub get
flutter analyze
flutter test

A passing Flutter test suite does not prove a successful release build, device run or Firebase distribution.

## Firebase field testing

.github/workflows/firebase-field-build.yml is manually dispatched. It installs Java 17 and Flutter 3.47.2, builds a release APK and distributes it through Firebase App Distribution using repository secrets.

Do not trigger Firebase builds unless explicitly requested.

## Branch discipline

General source is maintained on main. Field-testing work uses ci/firebase-field-testing. Do not create temporary branches unless explicitly directed.

When a feature crosses backend and mobile, inspect the backend contract and current mobile implementation before editing either side.

## Current checkpoint

M1 foundation, M2 authentication/session and M3 patient core are complete. M4 pharmacist experience is active. The last documented M4.7 checkpoint involved ready-for-delivery integration and a test/application-loading issue; inspect current router exposure and test loading before redesigning architecture.

## Completion standard

A mobile feature is complete when the intended branch contains the implementation, the backend/API contract remains coherent, relevant tests are updated and run where available, no regression is hidden, and documentation reflects material checkpoint changes.

## AEGIS rule

This document is context only. Live source code, tests, migrations/API contracts and actual runtime behavior take precedence.
