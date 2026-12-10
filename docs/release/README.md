# Android release procedure

The production application id is `kz.qadam.qadam_events`. Current source version is `1.1.0+2`. A local private signing key is configured; copy it privately to a trusted build machine and never commit it. `docs/release/signing-certificate.txt` is public certificate metadata only.

```powershell
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=release/1.0.0/symbols --build-name=1.0.0 --build-number=1 --dart-define-from-file=env/demo.json
Copy-Item build/app/outputs/flutter-apk/app-arm64-v8a-release.apk release/1.0.0/QadamEvents-1.0.0-arm64.apk
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=release/1.1.0/symbols --dart-define-from-file=env/demo.json
Copy-Item build/app/outputs/flutter-apk/app-arm64-v8a-release.apk release/1.1.0/QadamEvents-1.1.0-arm64.apk
```

For live builds use `env/prod.json` only after supplying and testing the key/service. Never reuse symbol directories between builds; retain each archive with the corresponding APK SHA-256 and version.

On a connected phone:

```powershell
adb install -r release/1.1.0/QadamEvents-1.1.0-arm64.apk
adb shell am start -n kz.qadam.qadam_events/.MainActivity
```

Verify first launch, organizer/student flows, keyboard, photos/permissions, QR camera, video pause, native sharing, theme/session restoration, offline/error handling and live APIs on mobile data. Record real device model, Android version, installation date and result in `device-verification.md`. Take the real release About screenshot and record the two-minute product flow. No real-phone result is claimed until that file is filled.

Once the pair’s repository and reviewed history exist, publish actual releases with arm64 APKs and changelog notes, e.g. `gh release create v1.1.0 release/1.1.0/QadamEvents-1.1.0-arm64.apk --title "Qadam Events 1.1.0" --notes-file docs/release/notes-1.1.0.md`. This command is documentation, not evidence of publication. v1.0.0 must refer to a real milestone commit, not fabricated retrospective history.
