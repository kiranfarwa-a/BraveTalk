# BraveTalk: AI viva and presentation defence

## Problem
Students may know their project but freeze when a teacher asks questions, and have no one to practise with.

## Users
University students preparing for lab terminals, project vivas and oral exams.

## Why agentic
The examiner observes each answer, decides to go harder, easier, follow up or change topic, and remembers weak topics for the next attempt.

## Features
1. Add a project or subject (paste details)
2. Friendly, Normal or Strict examiner
3. Voice or text viva in English or Urdu, hands-free option, hints
4. Report: readiness, feedback and a better answer for each question, filler words
5. Weak topics tested first next time
6. Revision card
7. Progress per attempt
8. Viva tips (offline)
9. Presentation Defence: speak the presentation, get content feedback, time and filler words, then answer questions about it

## Tools and technologies
Flutter (Dart), SQLite, Firebase AI Logic, Gemini API, speech_to_text, flutter_tts, share_plus, Git and GitHub.

Firebase AI Logic is active when `lib/data/firebase_config.dart` is filled. Until then the app calls the Gemini API with the user's own key.

## Architecture and practices
Layers: `presentation`, `logic`, `domain`, `data`. Repository pattern for storage, Strategy pattern for examiner difficulty, three agent roles (Planner, Examiner, Coach), input checks, error handling, unit and widget tests.

## Out of scope
Accounts, cloud sync, payments, shared API key server.

## Business idea (future)
Free basic practice, a paid student plan and university plans.

## Limits
AI questions and scores can be wrong; check important answers with course material.
