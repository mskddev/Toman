# Flow (working title: Toman) 🌊

Flow is an offline-first personal finance application designed for people living in financially unstable environments. It gathers income, expenses, and banking activity from multiple sources into a single place so users can understand where their money goes, track their financial behavior, and make better decisions over time.

The app runs entirely on-device. Bank transactions are imported and parsed locally from incoming SMS alerts without any third-party APIs or cloud databases, and raw messages are never uploaded to any server. This keeps the user's financial data private and makes the app usable without a reliable internet connection — a realistic constraint in the markets it targets.

---

## Key Features

* 📱 **Offline-First Storage**: Powered by a reactive SQLite database using **Drift**. No internet connection required for core functionality.
* 📨 **Automatic Bank Import**: Parses transaction details (amounts, types, balances) locally using customizable regex parsers.
* 📊 **Local Analytics**: Computes health score, spending trends, category breakdowns, and a cash-flow calendar entirely on-device.
* 🎨 **Calm, Readable Design**: Material 3 UI with Persian font support (`Peyda`) and light/dark themes.
* 🔒 **Privacy First**: Raw messages are processed and stored locally on the device; they are never uploaded to any servers.

---

## Directory Structure

* [lib/](file:///Users/masoud/IdeaProjects/Flow/lib) - Core application codebase.
  * [core/](file:///Users/masoud/IdeaProjects/Flow/lib/core) - Styling, animations, and shared utilities.
  * [database/](file:///Users/masoud/IdeaProjects/Flow/lib/database) - Drift SQLite database schema and repositories.
  * [features/](file:///Users/masoud/IdeaProjects/Flow/lib/features) - App feature modules, including [analytics/](file:///Users/masoud/IdeaProjects/Flow/lib/features/analytics) (calculators and models) and [home/](file:///Users/masoud/IdeaProjects/Flow/lib/features/home) (dashboard).
* [test/](file:///Users/masoud/IdeaProjects/Flow/test) - Unit, UI, and dynamic integration test suites.
* [docs/](file:///Users/masoud/IdeaProjects/Flow/docs) - Technical, Database, Design system, and roadmap documentation.

---

## Local Execution & Development

### 1. Prerequisites
Make sure you have Flutter installed and configured for your environment:
```bash
flutter doctor
```

### 2. Running the App
Start the app on a connected emulator or physical device:
```bash
flutter run
```

### 3. Running Test Suites
Flow has a complete test suite verifying parsers, database behavior, and widget trees:
```bash
flutter test
```

### 4. Running Emulator SMS Sync Test
Flow includes a dynamic integration test that pulls raw SMS alerts from your running Android emulator using `adb` and tests them against the parsers:
```bash
# Verify emulator is connected, then run:
flutter test test/device_sms_test.dart
```

---

## Documentation

* 🏛️ [Technical Architecture](file:///Users/masoud/IdeaProjects/Flow/docs/TECHNICAL.md) - Deep dive into state management, offline philosophy, and parser contracts.
* 🗄️ [Database Schema](file:///Users/masoud/IdeaProjects/Flow/docs/DATABASE.md) - Drift SQLite table models and relations.
* 🎨 [Design System](file:///Users/masoud/IdeaProjects/Flow/docs/DESIGN.md) - Typography, colors, and glassy aesthetics.
* 🚀 [MVP Status](file:///Users/masoud/IdeaProjects/Flow/docs/STATUS.md) - Active roadmap and outstanding features.
