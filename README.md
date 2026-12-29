# BraveTalk
A Flutter app where an agentic AI examiner helps students practise for vivas, in English or Urdu. See `SCOPE.md`.

## Code
- `lib/presentation/`: screens and voice
- `lib/logic/`: the agent and app state
- `lib/domain/`: models and examiner strategies
- `lib/data/`: AI gateway and SQLite repository
- `test/`: unit, widget, responsiveness, reliability and security tests
- `integration_test/`: full user journey on an Android emulator
- `security_tests/`: Firestore rules tests

## APK
Built by GitHub Actions. Download `BraveTalk.apk` from the latest release. AI requests go through Firebase AI Logic, so users do not need a key.
`web_prototype/` holds an earlier idea and is not part of the app.
