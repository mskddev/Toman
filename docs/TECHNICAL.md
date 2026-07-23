# Toman - Technical Architecture Documentation

## Overview

Toman is a personal finance application built with Flutter using an **offline-first** strategy. The application functions entirely without an internet connection and does not depend on cloud services or paid infrastructure for its core functionality.

All user data is stored locally on the device in a relational SQLite database. No backend is required for normal daily usage.

---

## Technology Stack

### Architecture Layers

| Layer | Technology |
|---|---|
| **Framework** | Flutter |
| **Language** | Dart |
| **State Management** | Riverpod (`flutter_riverpod`) |
| **Local Database** | Drift (SQLite) |
| **Key-Value Storage** | shared_preferences |

Flutter is responsible for:
- User Interface (Material 3 styling with custom glassmorphic accents)
- Local database access (Drift bindings)
- Business Logic
- Platform integration channels (SMS querying)

### Supported Platforms
- Android (primary target - supports direct SMS retrieval)
- iOS (supports UI/mock features)
- macOS / Windows / Linux

---

## State Management (Riverpod)

Toman uses `package:flutter_riverpod` as its dependency injection and reactive state notification framework. The app root is wrapped in a `ProviderScope`. Screens that need providers extend `ConsumerWidget` / `ConsumerStatefulWidget` and use `ref.watch` / `ref.read`.

- **databaseProvider** (`Provider<AppDatabase>`): Exposes the local Drift database instance at the root of the widget tree, automatically closing it (`ref.onDispose`) when the provider scope is destroyed. UI components consume it via `ref.watch(databaseProvider)` or `ref.read(databaseProvider)`.
- **themeProvider** (`NotifierProvider<ThemeNotifier, ThemeMode>`): Manages dynamic light/dark `ThemeMode`. Toggling from settings calls `ref.read(themeProvider.notifier).toggleTheme()`, which updates `MaterialApp`.
- **homeProvider** (`NotifierProvider<HomeNotifier, HomeState>`): Owns home-shell UI state — selected tab index, balance visibility, privacy lock, and SMS scan limit (persisted via `shared_preferences`).
- **Drift Streams**: Stream builders in the UI listen to reactive Drift query streams (e.g. `watchTotalBalance()`), ensuring that database updates immediately redraw dashboard aggregates.
- **IndexedStack Tab Management**: The home shell keeps tab trees alive with an `IndexedStack`, preserving scroll offsets and stream subscriptions so tab switches do not force redundant database recalculations.

---

## Local Database (Drift + SQLite)

Drift compiles table definitions into type-safe code, handling connection management and schema upgrades. 

### Double-Defense Balance Security
To prevent total balance calculation discrepancies when card connections are repeatedly deleted and reconnected:
1. **Join Filtering**: The `watchTotalBalance` query executes an `innerJoin` between `transactions` and `bankConnections`. Transactions of deleted card connections are automatically excluded from dashboard aggregates.
2. **Garbage Collection (GC)**: Removing a bank card connection triggers an automatic table-level purge. Any transactions or SMS logs whose connection IDs are `null` or no longer belong to active bank connections are immediately wiped.

---

## UI Components & Premium Polish

### 1. Dashed Border Canvas Card (`_DashedBorderPainter`)
The "Connect Bank" buttons render a modern dashed rounded rectangle. Since native Flutter borders (`Border.all`) do not support dashed styles, we implement a custom canvas painter:
* Renders solid rounded corner arcs (`drawArc`) to preserve clean card shapes.
* Draws straight dashed line segments (`drawLine`) using high-performance vector math along the card's perimeters.
* Written using pure Dart/Flutter Canvas APIs to compile cleanly on all SDK versions.

### 2. Narrow Glassy Floating Navigation Bar
To maximize display viewport space and maintain a high-end visual design:
* **Stadium Profile**: Narrow layout (`56px` height, `28px` border radius) sitting floating above the content.
* **Font Awesome integration**: Utilizes `font_awesome_flutter` and `FaIcon` widgets to render brand and utility glyphs (`user`/`solidUser` for Profile, `gaugeSimple`/`chartSimple` for Dashboard, `creditCard`/`solidCreditCard` for Money).
* **Icon-Only Layout**: Removed text labels and active underline indicator pills; active selection is informed solely by filled icon styles and dynamic scaling.
* **Selection Highlighting**: Selected icon lights up in a solid blue accent color (`#51A2FF`), contrasted against semi-translucent inactive icons.

### 3. Grid-Based Connection Sheet
The "Connect Bank" bottom sheet layout presents options inside a 2-column grid of rounded cards (`BorderRadius.circular(16)`), aligning bank icons and labels vertically to create an organized card dashboard.

### 4. Single-Overlay Stacking Toast Notification Column
To display overlay notifications without overlapping:
* Spawns a single, global `OverlayEntry` containing a `SafeArea` and a `Column`.
* All active Toasts are rendered as children of this `Column`. The Flutter framework dynamically calculates layout positions based on the actual height of each Toast, natively supporting multi-line messages without text truncation or overlaps.
* Swipe-to-dismiss is powered by nested `Dismissible` widgets, allowing users to swipe alerts away horizontally or vertically.

---

## Bank Message Auto-Import Flow

To ensure complete user privacy and allow parsing while offline, the import flow is fully containerized on the client.

```
[Incoming Bank Message]
         │
         ▼
[Platform Input] (SMS or banking notification)
         │
         ▼
[Stored in local DB: sms_messages (pending)]
         │
         ▼
[UI Notification / Confirm Prompt]
         │
  ┌───────┴───────┐
  ▼               ▼
[Approved]    [Rejected]
  │               │
  ▼               ▼
[Create Transactions] ──> [Update sms_messages Status]
```

---

## Modular Bank Parser Architecture

The import system uses a plugin-like parser registry so each bank gets its own parser without touching the core import flow.

### Parser Contract
Every bank parser implements the same interface:
```dart
abstract class BankParser {
  String get bankType;
  bool canParse(String sender, String body);
  ParsedTransaction? parse(String body);
}
```
* `canParse` evaluates keywords and brand masks (e.g., matching sender `BLU` or body text containing bank keywords).
* `parse` normalizes Persian digit characters, extracts the transaction amount (converting Rials to Tomans when applicable), and parses the remaining ledger balance.

### Current Parsers
- `BluParser`
- `SaderatParser`

---

## Dynamic Integration Testing

Toman includes a dynamically connected test suite that runs against actual device data:
* **Dynamic adb Querying**: Running `flutter test test/device_sms_test.dart` executes a process call on the host machine to run `adb shell content query --uri content://sms/inbox`.
* **Parser Validation**: It dumps your active emulator/device SMS inbox to a local JSON cache (`test/fixtures/device_sms.json`) and runs your active bank parsers against all messages, verifying that no raw device texts throw exceptions or fail rules.
* **Offline Fallback**: Wrapped in a safety `try-catch` block; if `adb` is missing or no device is connected, the test seamlessly falls back to testing against the last cached inbox snapshot.
