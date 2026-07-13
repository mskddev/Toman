# Flow - Technical Architecture Documentation

## Overview

Flow is a personal finance application built with Flutter using an **offline-first** strategy. The application functions entirely without an internet connection and does not depend on cloud services or paid infrastructure for its core functionality.

All user data is stored locally on the device. No backend is required for normal daily usage.

---

## Technology Stack

### Frontend

| Layer | Technology |
|---|---|
| **Framework** | Flutter |
| **Language** | Dart |
| **State Management** | Riverpod |
| **Local Database** | Drift (SQLite) |
| **Charts** | fl_chart |
| **Routing** | go_router |
| **Key-Value Storage** | shared_preferences |
| **Networking (future)** | dio |

Flutter is responsible for:

- User Interface
- Navigation
- Business Logic
- State Management
- Local database access
- Animations
- Cross-platform compatibility

### Supported Platforms

- Android (primary target)
- iOS
- macOS
- Windows
- Linux
- Web (future possibility)

---

## State Management (Riverpod)

Riverpod manages application state and ensures UI components automatically react to data changes.

It is **not** a database — it coordinates between repositories and the UI layer.

Examples of Riverpod-driven reactivity:

- Dashboard updates automatically after a transaction.
- Account balances refresh without manual UI interaction.
- Budgets recalculate automatically.
- Charts refresh automatically.
- Recent transaction lists update instantly.

Riverpod is the central communication layer between repositories and the user interface.

---

## Local Database (Drift + SQLite)

SQLite is the underlying database engine. Drift provides:

- Type-safe queries
- Database migrations
- Relationships
- Foreign keys
- Joins
- Compile-time validation
- Strong Dart integration

The application remains fully offline. No external database server, cloud services, or subscription fees are required.

---

## Offline-First Philosophy

Flow is designed to function entirely without an internet connection.

All core features work locally:

- Accounts
- Transactions
- Bank message import
- Notification-based transaction import
- Analytics
- Reports

Internet access is only needed for **optional future features**:

- Cloud synchronization
- Multi-device sync
- Remote backups
- User authentication
- Bank API integrations

The application must never depend on cloud infrastructure for normal daily usage.

---

## Native Android Integration

Flutter is the primary framework. Native Kotlin is only used when Flutter cannot directly access Android APIs.

Examples of platform-specific code:

- SMS reading
- Notification Listener Service
- Other Android-only platform features

Communication occurs through Flutter Platform Channels or well-maintained Flutter plugins. Platform-specific code remains isolated from the rest of the application.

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
[Stored in local DB: bank_messages (pending)]
         │
         ▼
[UI Notification / Confirm Prompt]
         │
 ┌───────┴───────┐
 ▼               ▼
[Approved]    [Rejected]
 │               │
 ▼               ▼
[Create Transactions] ──> [Update bank_messages Status to 'confirmed'/'rejected']
```

---

## Modular Bank Parser Architecture

The import system uses a plugin-like parser registry so each bank gets its own parser without touching the core import flow.

### Parser Interface

Every bank parser implements the same contract:

```dart
BankParser
  + canParse(sender: String, body: String) -> bool
  + parse(body: String) -> ParsedTransaction?
```

- `canParse` checks the sender and message body keywords.
- `parse` extracts amount, type, and balance from the raw message text.

### ParseResult

```
ParseResult
  + amount: Decimal
  + type: income | expense
  + balance: Decimal (nullable)
  + confidence: high | medium | low
```

### Parser Registry

A central `BankParserRegistry` holds all registered parsers. When a new message arrives:

1. The registry iterates through parsers calling `supports(sender)`.
2. The first matching parser runs `parse(message)`.
3. If no parser matches, the message is stored as `unparsed` for manual review.

### Adding a New Bank

To support a new bank:

1. Create a new parser class implementing `BankParser`.
2. Register it in `BankParserRegistry` (no other code changes needed).

### Current Parsers

- `BluParser`
- `MellatParser`
- `TejaratParser`
- `SaderatParser`

- **No Raw Message Uploads**: The raw message text and the `bank_messages` table are stored **strictly in the local database** and are never sent to any backend.
- **Conversion**: When a bank message is approved by the user, the app converts it into standard `transactions` which may be synced to a backend in the future.

---

## Currency Valuation & Caching Strategy

To support accurate financial reporting for users managing unstable currencies:

1. **Base Currency**: The user's primary currency (defaulting to Toman/IRT) is stored at the user profile level. All dashboard aggregates (Net Worth, Monthly Income/Expense) are calculated and displayed in this base currency.
2. **Exchange Rates**: Conversion rates for foreign currencies (e.g., USD, EUR) or commodities (e.g., Gold price per gram) are fetched from an external API.
3. **Valuation Only**: These rates are used purely for read-only valuation on the dashboard (e.g., converting a USD account balance to Toman for a unified Net Worth calculation) rather than executing exchanges or trades.
4. **Local Caching**: Exchange rates are cached locally on the client. If the device is offline, calculations fall back to the last successfully cached rates.

---

## Security Guidelines

1. **Local Storage Encryption**: The SQLite database on the client must be encrypted.
2. **Sensitive Data Isolation**: Raw message data, device identifiers, and parser patterns are classified as strictly local data. They must never be synced to external servers.
3. **Transport Security**: If a backend is introduced in the future, all communication must run over HTTPS with SSL pinning.

---

## Design Principles

The technical architecture follows these principles:

- Offline-first
- Cross-platform
- Modular
- Maintainable
- Type-safe
- Minimal platform-specific code
- No unnecessary cloud dependency
- Clean separation between Flutter and native Android functionality

The primary objective is to build a reliable, scalable personal finance application that delivers a polished user experience while remaining maintainable as the project grows.

---

## Future Backend Strategy

Version 1 of Flow does not require a backend.

All user data remains stored locally. If cloud functionality is introduced later, the backend must remain optional.

Potential future capabilities:

- Device synchronization
- Cloud backup
- User accounts
- Shared budgets
- Shared household finances
- Bank integrations
- Remote API access

The backend should extend the application rather than replace the offline-first architecture.
