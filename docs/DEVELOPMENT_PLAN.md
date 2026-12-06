# StokoGen Mobile — Development Plan

**Total: 8 stages, 36 steps.** Mirrors the three releases in [MOBILE_APP_FEATURES.md §16](../MOBILE_APP_FEATURES.md). Complete one feature vertically (Data → Domain → Presentation → DI → Route → Tests) before starting the next. Tick boxes as you go.

Rough effort (1 senior dev, ~1 designer part-time): Stages 0–3 ≈ 4 weeks, Release 1 total ≈ 9–10 weeks, Release 2 ≈ +7 weeks, Release 3 ≈ +7 weeks, Hardening ≈ 2 weeks. Parallel devs shorten this since features are independent.

---

## Status (end of day 1)

**Built (analyze clean, 227 unit tests passing):** auth + password flows + profile, role shell, branch switch, realtime, menu, tables, customers/loyalty, POS, orders/payments/receipts, kitchen, my shift, reservations, inventory, purchasing/recipes, dashboard, reports, business settings/billing, staff/shifts/attendance, all Super Admin screens.

**Verified on a real phone (Business Admin only):** login, dashboard, orders, tables, More menu, POS menu loading, branch chip, curved primary app bar + matching bottom nav.

**NOT yet verified:** write flows (place order, pay, release table, clock in/out, create/edit/delete anywhere), Kitchen / Super Admin / Manager / Inventory / Warehouse / Waiter roles on the phone, realtime on device, receipts PDF, dark theme (forced light for now).

**Known issues / next session**
- Cashier test account is rejected by the API; need valid credentials (kept in the git-ignored `.env.local`, never committed).
- Android build needs `kotlin.incremental=false` (project on D:, pub cache on C:) and `image` pinned to 4.8.0 (4.11 breaks the `pdf` package).
- Role walkthrough per role + fix bugs found; golden tests; flavors/app icon/splash; CI; release build.
- Domain layer imports `core/network/paginated.dart` (Dio) — move `Paginated` to a Dio-free file.
- Each feature ships its own PagedCubit/PagedListView/FormSheet copies; consolidate into `shared/`.

## Stage 0 — Analysis (3 steps)
- [ ] 1. Review features doc + API reference; list endpoints per feature, roles, and open questions for the backend team
- [ ] 2. Confirm decisions: flavors (dev/staging/prod), min Android/iOS versions, tablet support, printing method (thermal via Bluetooth/share link), push notifications timing
- [ ] 3. Design: neumorphic design-system Figma/mock for Login, Cashier home, POS, Kitchen (validate contrast)

## Stage 1 — Project setup (5 steps)
- [x] 4. `flutter create`, package id, flavors + env config, lints, Outfit font, app icon/splash
- [x] 5. Dependencies: flutter_bloc, bloc_test, go_router, dio, get_it, freezed, json_serializable, equatable, dartz, flutter_secure_storage, hive, web_socket_channel, connectivity_plus, mocktail, build_runner
- [x] 6. Folder skeleton (core/shared/features), DI container with per-feature modules
- [x] 7. Design system: tokens, theme (light/dark), Neu* components, golden tests
- [ ] 8. CI: format + analyze + test on push

## Stage 2 — Core (6 steps)
- [x] 9. (base client + error mapper done; pagination model pending) Dio client, base interceptors, error → Failure mapper, pagination model
- [x] 10. Secure token storage + auth interceptor with **single-flight rotating refresh**
- [x] 11. GoRouter: guards, role shells, unknown route, redirect rules
- [ ] 12. WebSocket service (auth, reconnect, resubscribe on refresh/branch switch)
- [ ] 13. Shared widgets: skeletons, empty/error states, connection + subscription banners, dialogs/sheets
- [ ] 14. Formatters: currency (business), time (branch tz), validators

## Stage 3 — Auth & session (3 steps)
- [ ] 15. (login, session restore, logout done; first-login password change + forgot password pending) Login, `me`, logout, first-login password change, forgot password (OTP)
- [ ] 16. Role-based home routing, branch switcher, profile/settings, language/theme
- [ ] 17. Subscription state (grace / read-only / suspended) + announcements

## Stage 4 — Release 1: Front of house (7 steps)
- [ ] 18. Menu read (categories, items, variants, addons, modifiers, combos, offers) with local cache
- [ ] 19. Tables / floor view + release table
- [ ] 20. POS: cart, order types, customer attach, discounts, tax/service/delivery → create order
- [ ] 21. Orders list/detail/edit/cancel, live updates
- [ ] 22. Payments: split, loyalty points partial payment, receipts (print/share)
- [ ] 23. Kitchen board: ticket flow NEW→SERVED, item status, priority, sound/haptics
- [ ] 24. Attendance: clock in/out (all staff) + My shift
- **Milestone: Release 1 (MVP) QA + beta**

## Stage 5 — Release 2: Owner & Super Admin (5 steps)
- [ ] 25. Business Admin / Manager dashboard + reports (sales, payments, top items, inventory, purchases)
- [ ] 26. Reservations + customers + loyalty history; reservation → order
- [ ] 27. Menu quick edit (sold-out toggle, basic editing)
- [ ] 28. Inventory: stock, low stock, goods receiving, adjustments, wastage
- [ ] 29. Super Admin: income dashboard, customers overview, businesses (detail, change plan, trial, extend, suspend, resend login), invoices, plan requests
- **Milestone: Release 2 QA**

## Stage 6 — Release 3: Full management (4 steps)
- [ ] 30. Staff, shifts, attendance management; branch/table/warehouse settings; business profile, loyalty settings, billing page
- [ ] 31. Purchasing: suppliers, purchase orders, supplier payments/ledger, transfers, recipes
- [ ] 32. Super Admin: plans & limits, coupons, announcements, audit log, platform settings, super admins, read-only business view
- [ ] 33. Push notifications (when backend supports them)

## Stage 7 — Hardening & release (3 steps)
- [ ] 34. Integration tests for critical flows; role/permission matrix verification; performance (rebuilds, list virtualization, shadow cost); tablet/landscape pass; accessibility pass
- [ ] 35. Production config: remove debug logging, obfuscation, signing, Android/iOS release builds
- [ ] 36. Store listing, crash reporting/analytics, staged rollout

---

## Step order rationale
Auth/core first (everything depends on it) → POS + kitchen (revenue-critical, tested together because of live updates) → owner reporting → deep management. Each stage ends in a runnable build.

## Decisions (confirmed / defaulted)
1. **Phone-first** (confirmed); tablet/landscape layouts added later for POS and kitchen.
2. Receipts: share/PDF in v1; Bluetooth thermal printing deferred (default).
3. Offline: read-only cache of menu/tables; no offline order creation (default).
4. Language: English only, strings kept l10n-ready (default).
5. Push notifications: when backend supports them (Release 3).
