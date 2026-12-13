# lifeos_app

LifeOS unified Flutter client (iOS, macOS, Android scaffold), built on the
`lifeos_ui` design system and `LifeOSTokens`.

## Run

```sh
flutter pub get
flutter run -d macos          # macOS (Impeller/Metal)
flutter run -d <ios-sim-id>   # iOS Simulator
flutter run -d 127.0.0.1:6555 # Genymotion Android (adb)
```

Golden tests render the Today shell in Dark EN, Light EN, and Dark RTL AR:

```sh
flutter test --tags golden
```
