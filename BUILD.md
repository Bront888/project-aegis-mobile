# OSBRONT Mobile Build Document

> **Project:** Project Aegis / OSBRONT  
> **Mobile repository:** `Bront888/project-aegis-mobile`  
> **Primary development branch:** `ci/firebase-field-testing`  
> **Public product name:** OSBRONT  
> **Tagline:** Every Life Within Reach.  
> **Mission:** Make Africa the world's most connected healthcare ecosystem, ensuring no African is denied healthcare because of where they live.

---

## 1. Purpose of This Document

This file is the persistent build context for the OSBRONT mobile application.

It exists so future development sessions can quickly understand:

- what has already been built;
- the current architecture;
- the active branch and development rules;
- the mobile roadmap;
- the current sprint and exact implementation status;
- what the backend already provides;
- what should be built next;
- testing and release expectations.

**Do not restart or redesign the application architecture without first inspecting the existing implementation and this document.**

When a sprint is completed, update this document before beginning the next sprint.

---

## 2. Product Context

OSBRONT is a healthcare platform designed around safe access to medicines and connected healthcare services across Africa.

The mobile application supports multiple authenticated roles:

- Patient
- Pharmacist
- Courier
- Admin

The mobile application communicates with the OSBRONT FastAPI backend.

The backend is the authority for:

- authentication and authorization;
- user roles;
- pharmacy and professional verification;
- order state;
- prescription safety;
- courier assignment and delivery state;
- payment and financial state.

The mobile application is responsible for presenting these capabilities through role-specific experiences.

---

## 3. Brand / UI Direction

OSBRONT visual identity:

| Token | Value |
|---|---|
| OSBRONT Blue | `#0B63F6` |
| Deep Navy | `#071A3D` |
| Reach Cyan | `#22C7F2` |
| White | `#FFFFFF` |
| Soft Cloud | `#F3F6FA` |
| Signature gradient | `#0B63F6 → #22C7F2` |

Typography:

- Manrope

Design personality:

- Elegant
- Classic
- Clean
- Confident
- Human
- Technological

The gradient should be used deliberately rather than excessively.

Shared UI components should be preferred over role-specific duplicated implementations when the interaction/design is common.

---

## 4. Current Technical Stack

### Mobile

- Flutter
- Dart
- Dio
- flutter_secure_storage
- Google Fonts
- Flutter Test

### Current SDK constraints

From `pubspec.yaml`:

- Dart SDK: `^3.12.2`
- Flutter dependencies are managed through `pubspec.yaml`

### Architecture

The application follows a feature-oriented layered architecture:

```
lib/
├── app/
├── core/
└── features/
    ├── auth/
    ├── courier/
    ├── patient/
    ├── pharmacist/
    └── prescription/
```

Feature layers generally follow:

```
presentation/
domain/
data/
```

Typical flow:

```
UI
 ↓
Domain repository contract
 ↓
Repository implementation
 ↓
ApiClient / Dio
 ↓
FastAPI backend
```

Do not bypass the repository/domain layer for feature API calls unless there is a documented architectural reason.

---

## 5. Authentication / Session

Authentication is already implemented.

The application uses:

- authenticated user model/entity;
- role information;
- access token;
- secure storage;
- authentication gate;
- role-aware routing;
- authenticated shell.

The authenticated shell presents role-specific navigation and destinations.

Current roles:

```
Patient
Pharmacist
Courier
Admin
```

Role authorization is handled through the existing router/route guard.

---

## 6. Repository / Branch Rules

### Backend

Backend changes belong on:

```
main
```

### Mobile

Mobile application changes belong on:

```
ci/firebase-field-testing
```

### Firebase

**Do not trigger Firebase builds automatically.**

Only trigger a Firebase field-testing build when explicitly requested.

### Development discipline

Before changing code:

1. Inspect the current implementation.
2. Identify existing repository contracts, models, pages, routing, and tests.
3. Reuse existing patterns.
4. Make the smallest coherent change.
5. Add/update tests.
6. Verify locally when possible.
7. Update this build document after the sprint/capability is complete.

Never claim a test suite is green unless the result has actually been verified.

---

# 7. Mobile Roadmap

## M1 — Foundation

**Status: COMPLETE**

Completed:

- Flutter application foundation
- OSBRONT branding
- application theme
- base routing
- shared shell
- core networking
- secure storage foundation

---

## M2 — Authentication & Session

**Status: COMPLETE**

Completed:

- login flow
- authentication state
- authenticated user model
- access-token handling
- secure session storage
- authentication gate
- role-aware routing
- logout/session handling

---

## M3 — Patient Core Experience

**Status: COMPLETE**

Completed patient capabilities include:

- patient dashboard/home
- medicine search
- pharmacy selection
- order entry
- patient orders
- order details
- prescription-related patient flows
- care updates
- patient profile
- shared navigation

---

## M4 — Pharmacist Experience

**Status: COMPLETE**

### M4.1 — Pharmacist foundation
Complete.

### M4.2 — Pharmacist dashboard
Complete.

Includes:

- pharmacist workspace
- dashboard metrics
- quick actions
- shared navigation

### M4.3 — Pharmacist orders
Complete.

### M4.4 — Order review
Complete.

### M4.5 — Prescription review
Complete.

### M4.6 — Prescription processing gate
Complete.

### M4.7 — Ready-for-delivery workflow
Complete.

Current pharmacist order workflow:

```
Pending
  ↓
Pharmacist Review
  ↓
Processing
  ↓
Ready for Delivery
  ↓
Courier Workflow
```

The backend enforces the corresponding order-state transitions and pharmacist verification requirements.

---

# 8. M5 — Courier Experience

**Status: IN PROGRESS**

M5 is being developed incrementally.

## M5.1 — Courier workspace foundation

**Status: COMPLETE**

Implemented:

- courier home page
- courier repository
- courier delivery entity/model
- delivery queue retrieval
- available delivery metric
- active delivery metric
- loading state
- error state
- empty state
- courier routing through authenticated shell

---

## M5.2 — Courier dashboard actions

**Status: COMPLETE**

Implemented:

- Current Delivery section
- Quick Actions
- Deliveries
- Scan package
- Earnings
- Support
- active delivery prioritization
- responsive quick-action layout

---

## M5.3 — Dedicated Delivery Queue

**Status: COMPLETE**

Implemented:

- dedicated Deliveries page
- Available deliveries
- Active deliveries
- Available / Active metrics
- pull-to-refresh
- refresh action
- delivery cards
- empty state
- loading state
- error state
- navigation from delivery cards to details

The courier Deliveries bottom-navigation destination is wired to the dedicated queue.

---

## M5.4 — Delivery Details

**Status: COMPLETE**

Implemented:

- dedicated delivery details page
- API-backed delivery detail loading
- medicine information
- order number
- quantity
- prescription requirement
- delivery status
- active-delivery messaging
- available-delivery navigation
- active-delivery navigation
- delivery detail tests

Last verified state:

**M5.4 was locally reported clean.**

---

## M5.5 — Accept Delivery

**Status: COMPLETE**

Backend capability already existed:

```
POST /orders/{order_id}/accept
```

Backend behavior:

- requires verified courier;
- order must be `ready_for_delivery`;
- order must not already have a courier;
- assigns the current courier;
- keeps the order status as `ready_for_delivery`.

Mobile implementation:

- added `acceptDelivery(int orderId)` to the courier repository contract;
- implemented the POST request in the repository implementation;
- added an **Accept delivery** action to delivery details;
- action is only exposed for available/ready deliveries;
- added loading state while accepting;
- successful acceptance returns to the delivery queue;
- queue refreshes after successful acceptance;
- success feedback is displayed;
- added widget-test coverage;
- updated repository test fakes.

**Verification:** User confirmed M5.5 clean after implementation and test verification.

---

## M5.6 — Start Delivery

**Status: COMPLETE**

Planned backend endpoint already exists:

```
POST /orders/{order_id}/start-delivery
```

Expected flow:

```
Ready for Delivery
  ↓
Accepted by Courier
  ↓
Start Delivery
  ↓
Out for Delivery
```

Implemented:

- added `startDelivery(int orderId)` to the courier repository contract;
- wired `POST /orders/{order_id}/start-delivery` through the repository;
- tracked whether a delivery is assigned to the current courier using the backend `courier_id` field;
- separated unassigned ready orders from assigned ready orders in the courier queue/dashboard;
- exposed **Start delivery** only for assigned `ready_for_delivery` orders;
- added loading/error feedback for the start action;
- successful transition returns to the delivery queue and refreshes the queue;
- added widget-test coverage for the start action;
- updated repository test fakes.

Backend remains authoritative for authorization and state transition.

**Verification:** User confirmed the courier test suite is green after implementation.


---

## M5.7 — Complete Delivery

**Status: COMPLETE**

Existing backend capability:

```
POST /orders/{order_id}/complete-delivery
```

Expected flow:

```
Out for Delivery
  ↓
Complete Delivery
  ↓
Delivered
```

Requirements:

- only assigned courier;
- delivery must be `out_for_delivery`;
- backend validates the state transition;
- mobile must show an explicit completion action;
- successful completion refreshes the queue/details state.

---

## M5.8 — Delivery History

**Status: COMPLETE**

Implemented:

- courier-scoped GET /orders/history;
- only the authenticated courier's delivered orders are returned;
- courier delivery-history repository method;
- dedicated Delivery History page;
- loading, error, empty, refresh, and detail states;
- history navigation from the courier Deliveries page;
- widget-test coverage;
- updated repository fakes.

**Verification:** User confirmed the complete Flutter test suite is green.

---

## M5.9 — Courier Profile / Support

**Status: COMPLETE — TESTS GREEN**

Backend:

- added GET /users/me/courier-profile;
- endpoint is restricted to the authenticated courier;
- exposes the courier's account, vehicle, coverage, emergency-contact, and verification information;
- added backend coverage for the self-profile endpoint.

Mobile:

- added courier profile entity/model/repository;
- added API-backed Courier Profile page;
- added account, vehicle, coverage, emergency-contact, and verification sections;
- added loading/error/retry states;
- connected the courier Profile destination to the dedicated profile page;
- added dedicated Courier Support page;
- connected the dashboard Support quick action to the support page;
- added widget-test coverage for profile and support.

Backend remains authoritative for the courier's profile and verification state.

---

## M5.10 — Courier Integration & Hardening

**Status: PLANNED**

Includes:

- end-to-end courier flow verification;
- state refresh consistency;
- navigation hardening;
- error handling;
- unauthorized/forbidden handling;
- stale delivery handling;
- API conflict handling;
- UI polish;
- test coverage;
- field-testing preparation.

---

# 9. Overall Future Roadmap

After M5:

| Backend | Mobile | Capability |
|---|---|---|
| Integration 1 | Integration 1 | Cross-role integration |
| S9 | M6 | Payments |
| S10 | M7 | Medicine Catalog |
| S11 | M8 | Live Tracking |
| S12 | M9 | Dispatch |
| S13 | M10 | Patient Care |
| S14 | M11 | Production Infrastructure |
| S15 | M12 | Security Hardening |
| S16 | M13 | Reliability |
| S17 | M14 | AI |
| S18 | M15 | Analytics |
| S19 | M16 | Localization |
| S20 | M17 | Advanced Logistics |
| S21 | M18 | Launch |

This roadmap is directional and may be refined as backend capabilities and product requirements evolve.

---

# 10. Backend Integration Reference

The mobile application currently depends on the OSBRONT FastAPI backend.

Important existing backend domains:

- authentication;
- users and roles;
- pharmacies;
- pharmacist verification;
- courier verification;
- orders;
- order ownership;
- prescription safety;
- order state machine;
- courier assignment;
- courier delivery transitions;
- payments/finance under development.

Courier order workflow currently supported by the backend:

```
ready_for_delivery
       │
       ├── POST /orders/{id}/accept
       │       ↓
       │   courier assigned
       │
       └── POST /orders/{id}/start-delivery
               ↓
        out_for_delivery
               ↓
        POST /orders/{id}/complete-delivery
               ↓
            delivered
```

Backend authorization is authoritative. The mobile UI must never be treated as the security boundary.

---

# 11. Testing Strategy

Every feature should have appropriate tests.

### Widget tests

Use for:

- page rendering;
- loading/error/empty states;
- user actions;
- navigation;
- visible role-specific behavior.

### Repository tests

Use for:

- endpoint invocation;
- response parsing;
- API error behavior;
- model mapping.

### Integration-level verification

Use when multiple layers need to be validated together.

### Required discipline

For every capability:

```
Implement
 ↓
Add/update tests
 ↓
Run tests
 ↓
Inspect failures
 ↓
Fix
 ↓
Run again
 ↓
Mark sprint complete
```

Never use a successful code write or Git commit as evidence that tests passed.

---

# 12. Current Development Position

At the time this document was created:

```
M1   ██████████ COMPLETE
M2   ██████████ COMPLETE
M3   ██████████ COMPLETE
M4   ██████████ COMPLETE
M5.1 ██████████ COMPLETE
M5.2 ██████████ COMPLETE
M5.3 ██████████ COMPLETE
M5.4 ██████████ COMPLETE
M5.5 ██████████ COMPLETE
M5.6 ██████████ COMPLETE
M5.7 ██████████ COMPLETE
M5.8 ██████████ COMPLETE
M5.9 ██████████ COMPLETE
M5.10 █████████░ IMPLEMENTED / VERIFY
```

**Verification:** User confirmed the complete Flutter test suite is green.

---

## M5.10 — Courier Earnings

**Status: IMPLEMENTED — TEST VERIFICATION PENDING**

Financial architecture decision:

- courier finance is ledger-first;
- CourierProfile does not store authoritative balance fields;
- completed deliveries create one fixed courier earning;
- earning amount is stored in integer kobo with NGN currency;
- earning creation is tied to successful delivery completion;
- earning creation is idempotent at the order level;
- courier balance is derived from ledger entries;
- mobile reads authoritative financial values from the backend;
- withdrawals are not executed in M5.10 and remain part of S9 Payments & Finance;
- initial earning policy is a configurable backend record seeded at ₦500 per completed delivery.

Backend:

- added courier earning policy, courier earning, and courier ledger structures;
- added migration;
- completed delivery now creates one earning and corresponding ledger credit;
- added courier-scoped earnings summary endpoint;
- added courier-scoped earnings history endpoint;
- added authorization and ownership coverage.

Mobile:

- added courier earnings entity/model/repository;
- added API-backed Courier Earnings page;
- added available balance, total earned, pending earnings, recent earnings, and withdrawal schedule messaging;
- connected the courier Earnings navigation destination;
- added widget-test coverage;
- injected the earnings repository through the router/shell for deterministic tests.

**Verification:** Pending local backend/mobile test execution.

---

## 9. Overall Future Roadmap

---

# 13. Working Rules for Future AI Development Sessions

When continuing this project:

1. Read this file first.
2. Inspect the actual current code before modifying anything.
3. Confirm the active branch before mobile changes.
4. Preserve the existing architecture.
5. Do not recreate already-completed features.
6. Do not assume an endpoint exists; inspect the backend when behavior matters.
7. Do not assume a test passes; run or obtain actual verification.
8. Keep backend changes on `main`.
9. Keep mobile changes on `ci/firebase-field-testing`.
10. Do not trigger Firebase builds unless explicitly requested.
11. Update this document when a sprint/capability changes status.
12. Keep implementation incremental and reviewable.
13. Prefer existing components, repositories, models, and navigation patterns.
14. Avoid speculative features that are not part of the current sprint.
15. If requirements conflict with existing architecture, inspect first and document the decision before making a structural change.

---

# 14. Definition of Done

A mobile sprint is considered complete only when:

- [ ] required implementation exists;
- [ ] API integration matches the backend contract;
- [ ] role/authorization behavior is respected;
- [ ] loading/error/empty states are handled where applicable;
- [ ] navigation is wired;
- [ ] relevant tests are added or updated;
- [ ] tests have actually been run;
- [ ] failures have been resolved;
- [ ] no unrelated architecture has been redesigned;
- [ ] this document has been updated;
- [ ] Firebase build has not been triggered unless explicitly requested.

---

## Document Maintenance

**This file is part of the project context, not disposable documentation.**

Update the relevant sprint section immediately after meaningful implementation milestones so that a future development session can recover the project's state directly from the repository.
