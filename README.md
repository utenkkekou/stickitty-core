# StickittyCore

A standalone Swift package extracted from Stickitty, a photo-based cat collection and sticker-journal app prototype. This repository contains the platform-independent domain logic and tests, not the complete iOS app, artwork or private data.

## What it implements

- Seeded capture resolution and affinity calculation
- Item ledger, economy and task rules
- Collection/reunion matching and anniversary scheduling
- Date and location-cell utilities
- Configuration resolution and fallbacks
- Merge mini-game logic and analytics event definitions

The core deliberately avoids SwiftUI, SwiftData and Vision dependencies so the rules can be tested independently.

## Run

Requires Swift 5.9 or later, on supported macOS or iOS targets.

```bash
swift test
```

The application UI and media assets are not included. This is a clean July 2026 source snapshot of the core. On 2026-12-29, swift test executed 121 unit tests with zero failures in an isolated package build. No App Store release or production usage is implied.
