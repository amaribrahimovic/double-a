# Karaoke Coach — Mobile

Flutter client for the delivery rating app. The user pastes a transcript,
the backend returns a **delivery plan**, and the app renders a karaoke UI to record and
score the performance. See the repo `docs/` and `../backend/` for the API contract.

## Architecture

Feature-first **GetX + repository pattern** with strict layer boundaries. The full
convention is documented in [`PROJECT_STRUCTURE.md`](PROJECT_STRUCTURE.md) — read it before
adding code. In short, imports flow downward only:

```
modules → services → data → domain → utils → core
```

`lib/app/` layers:

| Layer       | Purpose                                                        |
| ----------- | -------------------------------------------------------------- |
| `core/`     | Config, constants, styles, enums, network client (no features) |
| `utils/`    | Pure helpers (Result/Either, Failure, …)                       |
| `domain/`   | Entities + usecases (pure Dart, no Flutter/IO)                 |
| `data/`     | Retrofit repositories, DTOs, mappers (pure IO)                 |
| `services/` | Orchestration & session state (DI singletons)                 |
| `widgets/`  | Shared UI — `core/` (generic) and `feature/` (domain-aware)    |
| `modules/`  | Feature presentation — `bindings/` + `controllers/` + `views/` |
| `routes/`   | GetX route names + page definitions                            |

## Run

```bash
flutter pub get
flutter run                       # dev flavor (lib/main.dart)
flutter run -t lib/main_stg.dart  # staging
flutter run -t lib/main_prod.dart # production
```

> Dart-side flavors (`Flavor` enum in `lib/flavors.dart`) are wired. Native
> `--flavor` build variants (Android product flavors, iOS schemes) are **not** set up yet —
> add them when you need per-flavor bundle IDs / signing.

## Codegen

Retrofit repositories and JSON DTOs are generated. After adding or changing an
`@RestApi` / `@JsonSerializable` class:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Test

```bash
flutter analyze
flutter test
```

`test/` mirrors `lib/` path-for-path.
