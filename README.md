# BraveTalk
A Flutter mobile app that uses agentic AI to practise difficult conversations by voice or text, in English or Urdu.

## Agent loop
1. Plan: chooses a role, scene and difficulty using memory of past weak points.
2. Observe, decide, act: scores each reply and picks continue, push_back, ease_off, coach or end.
3. Reflect and remember: writes a report and saves a weak point for the next session.

## Code
- `lib/agent.dart`: the AI agent
- `lib/main.dart` and `lib/screens/`: screens and voice
- `SCOPE.md`: idea, scope and modules
- `test/agent_test.dart`: agent test with a fake AI
- `web_prototype/`: the earlier web version

## APK
GitHub Actions builds it on every push. Download `BraveTalk.apk` from the Releases page.
Each user enters their own Gemini API key in the app. Never commit a key.
