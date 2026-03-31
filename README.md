# Fat Loss AI App

An iOS app for fat-loss tracking and coaching, built with SwiftUI.

The project combines daily logging with a lightweight metabolic model so users can track weight, diet, exercise, and estimate future weight trends instead of only recording calories.

## Current Scope

This repository currently contains the iOS client.

Implemented features include:

- onboarding and profile setup
- weight, diet, and exercise logging
- dashboard with charts and daily summaries
- BMR / TDEE calculation
- 30 / 60 / 90 day weight prediction
- AI coach chat with configurable model providers
- voice interaction for the coach
- HealthKit integration
- reminders and CSV export
- built-in food database for quick diet entry

## Tech Stack

- Swift
- SwiftUI
- SwiftData
- Charts
- HealthKit

## Project Structure

```text
.
├── ios/                 # iOS app source
├── PRD.md               # product requirements
├── ALGORITHM.md         # metabolic and prediction notes
└── ARCHITECTURE.md      # architecture notes
```

## Getting Started

### Requirements

- Xcode 15 or later
- iOS 17 SDK or later

### Run Locally

```bash
open ios/FatLoss.xcodeproj
```

Then build and run the `FatLoss` scheme in Xcode.

## AI Coach

The AI coach supports provider-based API configuration inside the app. You need to provide your own API key before using chat or voice coaching features.

## Notes

- The repository is currently local-first and stores app data on device.
- The architecture documents mention a backend direction, but this repository does not yet include a backend implementation.

## Documentation

- [Chinese README](./README_CN.md)
- [PRD](./PRD.md)
- [Algorithm Notes](./ALGORITHM.md)
- [Architecture Notes](./ARCHITECTURE.md)
