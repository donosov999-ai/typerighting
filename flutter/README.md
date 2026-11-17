# TypeFree Flutter · isolated integration candidate

This is the local Flutter migration of TypeFree. Legacy release baseline: `2fa2b77f032e77b759b29b44d223c7f91578597b` (TypeFree 2.60.4). The Tauri sources and installed user data are not a development target.

## Run locally

Use Flutter 3.47.5 / Dart 3.13.4. The private shared Synapse runtime must be available locally:

```sh
python3 tool/prepare_synapse_runtime.py
flutter pub get --offline
flutter test
flutter analyze
flutter run -d macos
```

The helper freezes the owner candidate outside this public checkout and verifies its recorded hashes on reuse. The ignored `pubspec_overrides.yaml` points to that local snapshot. No private Synapse artwork/source is committed here. Do not substitute another pet or vendor the private package into the public repository.

Web: `flutter build web --no-web-resources-cdn`, serve `build/web` on loopback. Web assets include the shared private runtime; do not publish this build without release review/authorization.

## Current implementation

- Seven main modes, 33 kids levels, three profiles, seven interface languages, two switchable templates, course/adaptive statistics, achievements, settings and offline audio.
- Legacy WebView migration, conflict-preserving recovery, history export/import and transactional local storage.
- Legacy nickname/PIN account with secure credential storage, merge rules, startup/after-session sync and deletion.
- Offline `tr_sessions` queue with stable device identity and idempotent retry.
- Desktop/web online leaderboard, weekly league, challenges and certificate sharing. Mobile store social features remain disabled; local practice works without sign-in or network.

The executable inventory is `docs/parity-matrix.json`; the readable report is `docs/PARITY_MATRIX.md`.

```sh
python3 tool/parity_matrix.py build
python3 tool/parity_matrix.py
python3 tool/verify_transfer_scope.py
```

The matrix covers 59 function groups and 71 design states. Task coverage, automated tests, native verification, visual comparison and Denis's acceptance are separate levels. It does not declare migration complete.

## Remaining release gates

- Physical iOS/Android/desktop checks, same-ID updates with real legacy data, interrupted writes and native file dialogs.
- Fresh reference/actual/overlay packages for the current build, all required language/profile/theme/viewport variants and Denis's design decision.
- Flutter desktop updater and signed release-channel verification.
- Live provider acceptance without synthetic data, store signing, version/build and release approval.

The candidate is not a production release. Do not publish Flutter sources to the current public repository and do not run store upload scripts without explicit authorization.
