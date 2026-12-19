# Development setup

Everything needed to build the app, the licensing tool and these docs on one machine.

## Prerequisites

| Tool | Used for |
| --- | --- |
| Flutter SDK (stable) with Android SDK | The app on Android tablets |
| Visual Studio with "Desktop development with C++" (on Windows) | The Windows build |
| Go | The licensing tool in `tools/licensing/` |
| Python 3 and `pip install zensical` | These docs |
| An Android tablet (Android 9 or newer) and a 58 mm Bluetooth thermal printer | Real-device testing |

Pin exact versions in `app/pubspec.yaml`, `tools/licensing/go.mod` and a `requirements-docs.txt` once code starts, and record them in the release notes.

## First run

```bash
git clone https://github.com/Mohmmad-ow/pharmacy-manager.git
cd pharmacy-manager

# docs
pip install zensical
zensical serve

# app (once app/ exists)
cd app
flutter pub get
dart run build_runner build     # Drift code generation
flutter run                      # pick the tablet or Windows
```

## Keys for development

- `tools/licensing` creates a **development** key pair in `~/.pharmacy-manager/dev-keys/` on first run.
- Debug builds embed the development public keys; release builds embed the production keys, injected at build time.
- Production private keys never touch this repository. See [Licensing](../security/licensing.md#protecting-the-private-keys).

## Checks before every commit

```bash
cd app
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

## Branches and commits

- `main` is always releasable; work happens on `feature/<id>-<short-name>` branches named after the [feature IDs](../product/features.md), for example `feature/F03-sales-counter`.
- The cloud edition lives on its own long-running branch `cloud/main` once work starts; see [Cloud edition plan](../cloud/plan.md).
- Commit messages start with the feature ID: `F06: record bonus units separately`.
