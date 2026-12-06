# StokoGen Mobile — AI Context & Engineering Rules

> Read this file first, before writing any code. It is the source of truth for architecture and conventions.
> Companion docs: [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) · [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) · [../MOBILE_APP_FEATURES.md](../MOBILE_APP_FEATURES.md) · [../MOBILE_API_REFERENCE.md](../MOBILE_API_REFERENCE.md)

## 0. Role

Act as a Senior Flutter Architect and Lead Mobile Engineer. Build a scalable, secure, maintainable, production-ready app for **StokoGen**, a multi-restaurant SaaS (POS, kitchen, tables, reservations, inventory, staff, reports).

## 1. Mandatory stack (do not substitute)

| Concern | Choice |
| --- | --- |
| Framework / language | Flutter / Dart |
| State management | **BLoC** (complex flows) / **Cubit** (simple state). Never Provider, GetX, Riverpod |
| Architecture | Clean Architecture, **Feature-First** |
| Navigation | GoRouter |
| Networking | Dio |
| DI | GetIt (optionally injectable) |
| Models | Freezed + Equatable, json_serializable |
| Secure storage | flutter_secure_storage (tokens only) |
| Local DB | Hive or SQLite only when required (offline cache) |
| Codegen | build_runner |
| Errors | Either via dartz (or fpdart) in domain/data boundary |
| Realtime | web_socket_channel (see API reference, live updates) |

## 2. Project structure

```
lib/
├── core/
│   ├── config/        # env (dev/staging/prod), flavors, app constants
│   ├── network/       # dio_client, interceptors (auth, refresh, logging), api_result
│   ├── error/         # Failure classes, exceptions, error mapper
│   ├── di/            # injection_container.dart + per-feature modules
│   ├── router/        # app_router.dart, guards, route names
│   ├── storage/       # secure_storage, local cache
│   ├── realtime/      # websocket service
│   ├── services/      # connectivity, printing, sound, notifications
│   └── utils/         # formatters (money, date in branch tz), validators
├── shared/
│   ├── design_system/ # tokens (colors, spacing, radius, shadows, typography), neumorphic widgets
│   ├── widgets/       # shared UI: skeletons, empty/error states, dialogs, sheets
│   ├── models/        # cross-feature models (Pagination, Money)
│   └── extensions/
├── features/
│   └── <feature>/
│       ├── data/          # datasources (remote/local), models (DTO), repositories_impl, mappers
│       ├── domain/        # entities, repositories (abstract), usecases
│       └── presentation/  # bloc|cubit, pages, widgets
├── app.dart
└── main.dart
```

Features: `auth`, `subscription`, `branch`, `dashboard`, `pos`, `orders`, `payments`, `tables`, `reservations`, `customers`, `kitchen`, `menu`, `inventory`, `purchasing`, `staff`, `attendance`, `reports`, `superadmin`, `settings`.

## 3. Layer rules (strict)

1. UI never calls APIs and holds no business logic.
2. BLoC/Cubit never touches data sources. It calls **use cases** only.
3. Data access goes through **repository interfaces** (domain) implemented in data.
4. **Domain is pure Dart**: no Flutter, no Dio, no JSON annotations. Entities are separate from DTOs; mappers convert.
5. No manual construction of services/repos — use GetIt.
6. Features must not import each other's `data` or `presentation`. Share via `domain` contracts, `core`, or `shared`.
7. All states and models immutable (Freezed/Equatable).
8. Errors flow as `Either<Failure, T>`; map `DioException` to `Failure` in one place (`core/error`).
9. No over-engineering: skip a use case wrapper only if truly trivial CRUD passthrough is unavoidable — default is one use case per action.
10. SOLID; small focused files (aim < 300 lines); no duplicate classes.

## 4. State management rules

- One BLoC/Cubit per concern. Never a god-BLoC.
- Every list/detail feature handles: **initial, loading, success, empty, error, refreshing, paginating, updating**.
- Use Freezed unions or a status enum + Equatable. Use `buildWhen`/`listenWhen`/`BlocSelector` to avoid rebuilds.
- Side effects (navigation, snackbars) go in `BlocListener`, never in `build`.
- Live updates: the realtime service emits events; BLoCs subscribe via a repository stream and merge into state.

## 5. Networking & auth (from MOBILE_API_REFERENCE.md)

- Base URL from environment config. **Never hardcode URLs or credentials.** Prod API: see API reference.
- Access token 4h, refresh token 7d, **refresh tokens rotate**. Save both after each refresh.
- Refresh must be **single-flight** (a lock/completer in the auth interceptor). On 401 refresh once, retry once; on failure log out.
- Handle 401/403/404/422/429/5xx per the API reference table. Subscription read-only state and plan-limit errors need dedicated UI.
- Timeouts: connect 15s, receive 30s. Retry only idempotent GETs.
- Pagination model shared in `shared/models`.
- Reconnect WebSocket after token refresh and after branch switch.
- Logout: call API, wipe tokens, close socket — even if the call fails.

## 6. Navigation

- GoRouter with centralized route table, `redirect` guards (unauthenticated, force password change, subscription state, role).
- **Role-based shells**: each role gets its own bottom-nav `StatefulShellRoute` (see features doc §4).
- Unknown route → friendly 404 page. Post-login redirect by role.

## 7. Security

- Tokens only in secure storage. No secrets in repo, logs, or screenshots.
- **Test credentials are never committed.** Keep them in a local, git-ignored `.env.local` / password manager.
- Redact `Authorization` in logs; logging interceptor is debug-only.
- Staff see only assigned branches; always send the branch context the API requires.

## 8. UI/UX standards

- Icons: **Lucide** only (`lucide_icons_flutter`); never mix icon sets or use Material `Icons`.
- Design language: **modern neumorphism** on the StokoGen brand palette — see [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md). Never hardcode colors, sizes, radii, or shadows; use tokens.
- Light theme first; dark theme supported via the same token structure.
- Skeleton loaders, meaningful empty states, human error messages with retry.
- Touch targets ≥ 48dp; text contrast ≥ 4.5:1 even on neumorphic surfaces (neumorphism's weak contrast is a known risk — put state and text on high-contrast colors, not just shadow).
- Optimized for one-hand use and busy staff: primary actions in the thumb zone, large POS buttons, haptics on key actions, sound on new kitchen tickets.
- Tablet/landscape layouts for POS and kitchen (adaptive via `LayoutBuilder`).
- Money and dates are formatted in the **business currency** and **branch time zone**.

## 9. Testing

- Unit: use cases, repositories (mock data sources with mocktail), mappers.
- `bloc_test` for every BLoC/Cubit.
- Widget tests for shared components and key pages; golden tests for design-system widgets.
- Integration tests for: login → role home, create order → pay → receipt, kitchen ticket flow, token refresh.
- Never call the real API in unit tests.

## 10. Workflow for the AI agent

Before coding: inspect existing project, installed dependencies, existing patterns; then propose a short plan.
While coding:
- Respect existing architecture; don't rewrite working code; no duplicates.
- Complete one feature vertically (Data → Domain → Presentation → DI → route → tests) before the next.
- No mock data in production features; no half-finished implementations or TODO stubs shipped.
- Verify imports; run `dart format .`, `flutter analyze`, relevant tests, and `dart run build_runner build --delete-conflicting-outputs` after model changes.
- If a requirement is unclear or an architectural decision is major, **ask first**.
- Update [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) checkboxes as steps complete.

## 11. Naming & style

- Files `snake_case.dart`; classes `PascalCase`; one public class per file where practical.
- Suffixes: `*Entity`, `*Model` (DTO), `*Repository`, `*RepositoryImpl`, `*RemoteDataSource`, `*UseCase`, `*Bloc/*Event/*State`, `*Cubit/*State`, `*Page`.
- Lints: `very_good_analysis` or `flutter_lints` + strict casts/inference. Prefer `const`. No `dynamic` unless decoding JSON.
- Commits: conventional commits (`feat(pos): …`).

## 12. Definition of done (per feature)

- [ ] Data, domain, presentation layers complete
- [ ] DI registered in the feature module
- [ ] Route + role guard added
- [ ] All states handled (loading/empty/error/refresh/pagination)
- [ ] Uses design-system tokens/widgets only
- [ ] Unit + bloc tests pass; `flutter analyze` clean
- [ ] Verified against API reference (real endpoints, real error cases)
