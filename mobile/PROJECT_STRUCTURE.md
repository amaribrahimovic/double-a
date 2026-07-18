# Flutter Project Structure (GetX + Repository Pattern)

A reusable file/folder structure template for Flutter projects. Feature-first, GetX-driven, with a clean separation between presentation, domain, data, and infrastructure layers.

---

## Top-Level Layout

```
project_root/
├── android/                  # Android platform code
├── ios/                      # iOS platform code
├── web/                      # Web platform code
├── macos/ linux/ windows/    # Other platform targets
├── assets/                   # Static assets
│   ├── images/
│   ├── icons/
│   ├── fonts/
│   └── lang/                 # i18n JSON files (en.json, sl.json, ...)
├── firebase/                 # Firebase config (optional)
├── test/                     # Tests — mirrors lib/ tree (see §Testing)
├── lib/                      # Dart source (see below)
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

---

## `lib/` Structure

```
lib/
├── main.dart                 # Default entrypoint
├── main_stg.dart             # Staging entrypoint (flavor)
├── main_prod.dart            # Production entrypoint (flavor)
├── flavors.dart              # Flavor configuration
├── app.dart                  # Root MaterialApp / GetMaterialApp
├── firebase_options/         # FlutterFire generated options per flavor
└── app/
    ├── core/                 # Cross-cutting infrastructure (no feature code)
    │   ├── config/
    │   │   └── config.dart           # App-wide config (env, flags)
    │   ├── constants/
    │   │   ├── app_strings.dart      # i18n string keys
    │   │   ├── endpoints.dart        # API endpoints
    │   │   ├── icons.dart            # Asset paths
    │   │   └── storage_keys.dart     # Local storage keys
    │   ├── enums/                    # Project-wide enums
    │   └── styles/
    │       ├── colors.dart
    │       ├── app_text_style.dart
    │       └── style_constants.dart
    ├── routes/               # Navigation
    │   ├── app_pages.dart    # GetPage definitions + bindings
    │   ├── app_routes.dart   # Route name constants
    │   └── notification_routing.dart
    ├── utils/                # Pure helpers (no UI, no Flutter widgets)
    │   ├── color/
    │   ├── date_time/
    │   ├── debouncer/
    │   ├── extensions/
    │   ├── external_launcher/        # Note: correctly spelled
    │   ├── failures/                 # Failure / Result types
    │   ├── files/
    │   ├── jwt/
    │   │   └── jwt_decoder.dart
    │   ├── locations/
    │   ├── price/
    │   ├── result/
    │   │   └── either.dart
    │   ├── routing/
    │   ├── text/
    │   ├── translation/
    │   └── type/
    ├── domain/               # Business logic (pure Dart, no Flutter)
    │   └── <feature>/
    │       ├── entities/             # Domain entities (UI-facing models)
    │       └── usecases/             # CompleteDelivery, AddDispatchItem, ...
    ├── data/                 # Data sources (pure I/O only)
    │   └── <feature>_repository/
    │       ├── <feature>_repository.dart     # @RestApi() abstract class
    │       ├── <feature>_repository.g.dart   # Generated Retrofit impl
    │       └── models/
    │           ├── *_dto.dart                # Wire-format DTO
    │           ├── *_dto_mapper.dart         # DTO → domain entity
    │           ├── *_request.dart            # Request payloads
    │           └── *_response_model.dart     # Response envelopes
    ├── services/             # Orchestration & session state (DI singletons)
    │   ├── auth_service.dart         # Combines auth_repository + storage
    │   ├── notification_service.dart
    │   ├── printer_service.dart
    │   ├── scanner_service.dart
    │   ├── translation_service.dart
    │   ├── remote_config_service.dart
    │   └── user_service.dart
    ├── widgets/              # Shared reusable widgets
    │   ├── core/                     # Truly generic, no domain knowledge
    │   │   ├── buttons/
    │   │   ├── chips/
    │   │   ├── dialogs/
    │   │   ├── inputs/
    │   │   ├── labels/
    │   │   ├── list/
    │   │   ├── page/
    │   │   ├── tables/
    │   │   └── tabs/
    │   └── feature/                  # Domain-aware shared widgets
    │       ├── bluetooth_scanner/
    │       ├── scanner/
    │       └── navigation/
    └── modules/              # Feature modules (presentation)
        ├── <standalone_feature>/     # e.g. auth/, notifications/
        │   ├── bindings/
        │   ├── controllers/
        │   └── views/
        └── <feature_group>/          # Organizational only, no module files here
            └── features/
                └── <sub_feature>/
                    ├── bindings/
                    ├── controllers/
                    └── views/
                        ├── <feature>_view.dart
                        ├── widgets/         # Feature-scoped widgets
                        └── dialogs/         # Feature-scoped dialogs
```

---

## Layer Boundaries (Important)

Strict rules — violating these is what causes architectural drift over time:

| Layer        | Allowed to import from                          | NEVER imports                 |
| ------------ | ----------------------------------------------- | ----------------------------- |
| `core/`      | nothing (only Flutter SDK + packages)           | anything in `app/`            |
| `utils/`     | `core/`                                         | Flutter widgets, `domain/`, `data/`, `services/`, `modules/` |
| `domain/`    | `core/`, `utils/`                               | Flutter widgets, `data/`, `services/` (no I/O in domain) |
| `data/`      | `core/`, `utils/`, `domain/` (entities for mappers) | `services/`, `modules/`, `widgets/` |
| `services/`  | `core/`, `utils/`, `domain/`, `data/`           | `modules/`, `widgets/`        |
| `widgets/`   | `core/`, `utils/`, `domain/` (entities only)    | `data/`, `services/`, `modules/` |
| `modules/`   | everything above                                | other modules (no cross-module imports) |

### `data/` vs `services/` — the rule

- **`data/`** = pure I/O. One repository = one API surface. No session state, no orchestration. If you remove the network you remove the file.
- **`services/`** = orchestration. Combines multiple data sources, holds session state (current user, active scanner, printer connection), handles side effects across the app. Lives for the app lifetime.

If a class only wraps a single repository call, it belongs in a usecase (`domain/`), not in `services/`.

---

## Module Pattern (GetX)

Each feature module follows the same triad:

```
modules/<feature>/
├── bindings/<feature>_binding.dart   # Get.lazyPut() dependencies
├── controllers/<feature>_controller.dart  # GetxController + Rx state
└── views/<feature>_view.dart         # GetView<Controller> (stateless)
```

### Standalone modules vs feature groups

Two kinds of folders under `modules/`:

1. **Standalone module** — contains `bindings/`, `controllers/`, `views/` directly. Example: `modules/auth/`.
2. **Feature group** — purely organizational, contains `features/` with nested modules. Example: `modules/atlas_dash/features/delivery/`.

**Rule:** any folder containing the `bindings/controllers/views/` triad **is a module**. Parent folders only group related modules and contain no `.dart` files of their own.

---

## Data Layer Pattern (Repository + Retrofit)

Each repository encapsulates a single API surface:

```
data/<feature>_repository/
├── <feature>_repository.dart       # @RestApi() abstract class with endpoints
├── <feature>_repository.g.dart     # build_runner generated
└── models/
    ├── <name>_dto.dart             # JSON-serializable wire format
    ├── <name>_dto_mapper.dart      # DTO → domain entity conversion
    ├── <name>_request.dart         # Request body payloads
    └── <name>_response_model.dart  # Envelope { success, data, error }
```

**Rule of thumb:**
- `dto` lives in `data/` and matches the API exactly.
- `entity` lives in `domain/<feature>/entities/` and is what the UI consumes.
- Mappers convert DTO → entity at the repository boundary.
- Controllers call **usecases**, not repositories directly.

---

## Domain Layer Pattern

Pure Dart business logic — no Flutter, no JSON, no HTTP:

```
domain/<feature>/
├── entities/
│   ├── delivery.dart
│   └── delivery_details.dart
└── usecases/
    ├── complete_delivery.dart      # class CompleteDelivery { call(...) }
    └── add_dispatch_item.dart
```

Controllers stay thin — they hold UI state and call usecases. Usecases orchestrate repositories and apply business rules.

For trivial features (a screen that just reads a list), it is fine to skip usecases and call the repository from the controller. Introduce `domain/` for features with real business rules.

---

## Routing

```
routes/
├── app_routes.dart           # abstract class Routes { static const HOME = '/home'; }
├── app_pages.dart            # List<GetPage> with bindings wired up
└── notification_routing.dart # Deep link / push notification handler
```

---

## Widgets — Core vs Feature

```
widgets/
├── core/        # Truly generic, no domain knowledge: AppButton, AppChip, AppDialog
└── feature/     # Domain-aware shared widgets: DispatchTile, DeliveryStatusChip
```

**Rule of thumb:**
- If the widget could be lifted into any other Flutter project unchanged → `widgets/core/`.
- If the widget knows about a domain entity but is reused across modules → `widgets/feature/`.
- If the widget is used in exactly one module → `modules/<feature>/views/widgets/`.

Don't grow a flat `widgets/` tree by widget *type* (buttons, dialogs, sheets) — it scales poorly past ~30 widgets.

---

## Naming Conventions

| Layer        | Suffix                       | Example                          |
| ------------ | ---------------------------- | -------------------------------- |
| View         | `_view.dart`                 | `delivery_view.dart`             |
| Controller   | `_controller.dart`           | `delivery_controller.dart`       |
| Binding      | `_binding.dart`              | `delivery_binding.dart`          |
| Usecase      | (no suffix, verb)            | `complete_delivery.dart`         |
| Repository   | `_repository.dart` (+ `.g.dart`) | `delivery_repository.dart`   |
| DTO          | `_dto.dart`                  | `delivery_details_dto.dart`      |
| DTO Mapper   | `_dto_mapper.dart`           | `delivery_details_dto_mapper.dart` |
| Request      | `_request.dart`              | `login_request.dart`             |
| Response     | `_response_model.dart`       | `dispatch_response_model.dart`   |
| Service      | `_service.dart`              | `printer_service.dart`           |
| Entity       | (no suffix)                  | `delivery.dart`, `dispatch.dart` |

- Folders and files: `snake_case`. **Spell-check folder names** — typos like `auht_repository` or `external_launcer` propagate into hundreds of imports and are costly to fix later.
- Classes: `PascalCase`.
- Translation keys: `snake_case` strings exported from `core/constants/app_strings.dart`.

---

## Testing

`test/` mirrors `lib/` exactly — same path, same filename + `_test.dart`:

```
lib/app/domain/delivery/usecases/complete_delivery.dart
test/app/domain/delivery/usecases/complete_delivery_test.dart

lib/app/modules/auth/controllers/auth_controller.dart
test/app/modules/auth/controllers/auth_controller_test.dart
```

Why: opening a file and pressing "go to test" should be unambiguous; coverage gaps become visible at a glance.

Folder pattern:

```
test/
├── app/
│   ├── core/
│   ├── utils/
│   ├── domain/
│   ├── data/
│   ├── services/
│   └── modules/
└── helpers/                  # Shared test fixtures, fakes, mocks
    ├── fixtures/
    └── mocks/
```

---

## Flavors & Entrypoints

- `main.dart` — default (usually dev).
- `main_stg.dart` — staging.
- `main_prod.dart` — production.
- `flavors.dart` — `enum Flavor { dev, stg, prod }` plus `F.appName`, `F.baseUrl`, etc.
- `firebase_options/` — generated `firebase_options_<flavor>.dart` files.

Run flavors with:
```
flutter run --flavor stg -t lib/main_stg.dart
flutter run --flavor prod -t lib/main_prod.dart
```

---

## Adding a New Feature (Checklist)

1. **Decide module placement**
   - Standalone? → `modules/<feature>/`
   - Part of an existing dashboard/flow? → `modules/<group>/features/<feature>/`
2. **Create module skeleton**
   ```
   modules/<feature>/
   ├── bindings/<feature>_binding.dart
   ├── controllers/<feature>_controller.dart
   └── views/<feature>_view.dart
   ```
3. **Register route** in `routes/app_routes.dart` and `routes/app_pages.dart`.
4. **Add domain entities** in `domain/<feature>/entities/` if introducing new concepts.
5. **Add usecases** in `domain/<feature>/usecases/` for non-trivial business logic.
6. **Add repository** in `data/<feature>_repository/` if a new API is involved.
   - Define DTOs + mappers + response envelope.
   - Run `dart run build_runner build --delete-conflicting-outputs`.
7. **Add translation keys** to `assets/lang/*.json` and constants to `core/constants/app_strings.dart`.
8. **Inject dependencies** in the binding (`Get.lazyPut`).
9. **Wire controller → view** via `GetView<Controller>` and reactive (`Obx`) bindings.
10. **Mirror tests** in `test/app/modules/<feature>/` and `test/app/domain/<feature>/`.

---

## Conventions Summary

- **Presentation:** `modules/` — bindings + controllers + views.
- **Domain:** `domain/` — entities + usecases (pure Dart).
- **Data:** `data/` — DTOs, repositories, mappers (pure I/O).
- **Orchestration:** `services/` — singletons that combine data sources or hold session state.
- **Shared UI:** `widgets/core/` (generic) and `widgets/feature/` (domain-aware).
- **Pure helpers:** `utils/` — every helper lives in a subfolder, never at `utils/` root.
- **Infrastructure:** `core/` — config, constants, enums, styles.
- **Navigation:** `routes/`.
- **Tests:** `test/` — mirrors `lib/` exactly.

Keep modules self-contained — a module reaches out only for:
`core/`, `utils/`, `domain/`, `data/`, `services/`, `widgets/`, `routes/`.
Never import from another module.
