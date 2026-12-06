# StokoGen Mobile

Flutter app for the StokoGen multi-restaurant SaaS (POS, kitchen, tables, reservations, inventory, staff, reports, platform admin).

**Stack:** Flutter · BLoC/Cubit · Clean Architecture (feature-first) · GoRouter · Dio · GetIt · Equatable · Flutter Secure Storage.
**Design:** modern neumorphism on the StokoGen brand palette, Lucide icons.

## Docs
- [AI context & engineering rules](docs/AI_CONTEXT_RULES.md)
- [Development plan / status](docs/DEVELOPMENT_PLAN.md)
- [Design system](docs/DESIGN_SYSTEM.md)
- [Product spec](MOBILE_APP_FEATURES.md) · [API reference](MOBILE_API_REFERENCE.md)

## Run
```bash
flutter pub get
flutter run                       # production API by default
flutter run --dart-define=API_BASE_URL=https://your-api.example.com
# Debug-only login prefill (values come from your shell, never from source):
flutter run --dart-define=DEV_EMAIL=you@x.com --dart-define=DEV_PASSWORD=...
```

## Quality
```bash
flutter analyze && flutter test
flutter build apk --release
```

## Security
No credentials in the repo. Local test accounts live in a git-ignored `.env.local`. Tokens are kept in secure storage only.
