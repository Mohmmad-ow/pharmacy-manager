# Pharmacy Manager app

Flutter app for Android and Windows. Product and design decisions are in [`docs/`](../docs); the build plan is milestone M0 onward.

## Layers

| Folder | Holds | May import |
| --- | --- | --- |
| `lib/domain` | Rules and value types: ULID, money, quantities, movements, audit entries, repository interfaces | Dart only |
| `lib/data` | Drift tables, encrypted connection, repository implementations | `domain` |
| `lib/ui` | Theme (mirrors `design/css/tokens.css`), formatting, localisation, screens | `domain`, `data` through interfaces |

## Rules the code enforces

- Every table has a ULID `id`, `pharmacy_id`, `device_id`, `created_at`, `updated_at`; editable tables also have `version` and `deleted_at` (`test/data/schema_checklist_test.dart`).
- Stock and money only change by appending to `movements`; totals come from the `batch_stock`, `medicine_stock` and `party_balances` views.
- Money is whole dinars (`Iqd`) or US cents (`UsdCents`); rates are stored ×100. No floating point in the schema.
- The database is SQLCipher, chosen with the `hooks.user_defines.sqlite3.source` setting in `pubspec.yaml`. Opening fails if SQLCipher is not the loaded library.
- Connections use WAL with `synchronous = FULL` and run `quick_check` on open.

## Commands

```bash
flutter pub get
dart run build_runner build   # after changing tables or views
flutter gen-l10n              # after changing lib/ui/l10n/*.arb
flutter analyze
flutter test
flutter run -d windows
```

Generated files (`*.g.dart`, `lib/ui/l10n/app_localizations*.dart`) are committed; CI fails if they are out of date.

On Windows, `flutter build windows` and `flutter run -d windows` need Developer Mode turned on (Settings → System → For developers) so Flutter can create plugin symlinks.
