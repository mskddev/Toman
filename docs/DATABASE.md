# Toman - Database Schema Documentation

## Overview

Toman uses a local relational database powered by **Drift (SQLite)**. To maintain user privacy and offline-first capabilities, all database storage resides strictly on the client device. 

The schema version is currently **schema version 5**.

---

## Schema Diagram

```
┌─────────────────┐           ┌──────────────────┐
│    accounts     │           │ bank_connections │
├─────────────────┤           ├──────────────────┤
│ id (PK, int)    │           │ id (PK, int)     │
│ name (text)     │           │ bank_type (text) │
│ type (text)     │           │ disp_name (text) │
│ createdAt (dt)  │           │ sync_enabled(bool)
└────────┬────────┘           └────────┬─────────┘
         │                             │
         │ 1                           │ 0..1
         │                             │
         │ 0..*                        │ 0..*
        ┌▼─────────────────────────────▼─┐
        │          transactions          │
        ├────────────────────────────────┤
        │ id (PK, int)                   │
        │ accountId (FK -> accounts.id)  │
        │ bankConnectionId (FK, null)    │
        │ amount (int)                   │
        │ balanceAfter (int, null)       │
        │ type (text)                    │
        │ title (text, null)             │
        │ description (text, null)       │
        │ smsId (text, null)             │
        │ createdAt (dateTime)           │
        └────────────────────────────────┘

┌──────────────────────────────────────┐
│             sms_messages             │
├──────────────────────────────────────┤
│ id (PK, int)                         │
│ smsId (text)                         │
│ sender (text)                        │
│ body (text)                          │
│ receivedAt (dateTime)                │
│ processed (bool)                     │
│ bankConnectionId (int, null)         │
└──────────────────────────────────────┘
```

---

## Tables

### 1. `accounts`
Represents places where liquid assets reside (e.g., bank cards, cash wallets, digital payment apps).

| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | `INTEGER` | Primary Key, Auto-increment | Internal unique account identifier. |
| `name` | `TEXT` | Not Null | Display name (e.g. "حساب اصلی", "کیف پول"). |
| `type` | `TEXT` | Not Null | Account type classification: `bank`, `cash`, `gold`, `crypto`, `investment`. |
| `createdAt` | `DATETIME` | Not Null, Default `currentDateAndTime` | Timestamp when the account record was created. |

### 2. `transactions`
Represents financial inflows, outflows, or transfer steps.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | `INTEGER` | Primary Key, Auto-increment | Unique transaction identifier. |
| `accountId` | `INTEGER` | Not Null, Foreign Key $\rightarrow$ `accounts(id)` | The account this transaction belongs to. |
| `bankConnectionId` | `INTEGER` | Nullable, Foreign Key $\rightarrow$ `bank_connections(id)` | The source bank connection, if imported automatically. |
| `amount` | `INTEGER` | Not Null | Value in Tomans (negative for expense, positive for income). |
| `balanceAfter` | `INTEGER` | Nullable | Account balance immediately following this transaction (as parsed from the SMS). |
| `type` | `TEXT` | Not Null | Transaction flow: `income`, `expense`, `transferIn`, `transferOut`. |
| `title` | `TEXT` | Nullable | Transaction short title. |
| `description` | `TEXT` | Nullable | Additional transaction context or note. |
| `smsId` | `TEXT` | Nullable | Linked source SMS identifier. |
| `createdAt` | `DATETIME` | Not Null, Default `currentDateAndTime` | Transaction timestamp. |

### 3. `sms_messages`
Stores raw logs of banking SMS alerts to prevent duplicate imports and track synchronization states.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | `INTEGER` | Primary Key, Auto-increment | Unique message identifier. |
| `smsId` | `TEXT` | Not Null | The device's telephony SMS unique identifier. |
| `sender` | `TEXT` | Not Null | The sender phone number or brand mask (e.g., `BLU`, `BankSaderat`). |
| `body` | `TEXT` | Not Null | The complete raw SMS text body. |
| `receivedAt` | `DATETIME` | Not Null | Date and time the SMS was received on the device. |
| `processed` | `BOOLEAN` | Not Null, Default `false` | Tracks whether the SMS has been parsed and turned into a transaction. |
| `bankConnectionId` | `INTEGER` | Nullable | The ID of the bank connection that parsed/owns this message. |

### 4. `bank_connections`
Represents active connections linking specific bank parsers to the auto-import engine.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | `INTEGER` | Primary Key, Auto-increment | Unique connection identifier. |
| `bankType` | `TEXT` | Not Null | Parser selector identifier (e.g., `blu`, `saderat`). |
| `displayName` | `TEXT` | Not Null | User-visible brand label (e.g., "بلوبانک", "بانک صادرات"). |
| `syncEnabled` | `BOOLEAN` | Not Null, Default `false` | Toggles whether background SMS syncing is active for this connection. |
| `lastSyncedAt` | `DATETIME` | Nullable | Timestamp of the last successful SMS synchronization execution. |
| `createdAt` | `DATETIME` | Not Null, Default `currentDateAndTime` | Connection configuration timestamp. |

---

## Migration History

* **Version 1**: Initial release schema (tables `accounts`, `transactions`, `sms_messages`).
* **Version 2**: Added the `bank_connections` table and added `bankConnectionId` column to `transactions`.
* **Version 3**: Added the `smsId` column to `sms_messages` to track platform-specific message hashes.
* **Version 4**: Added `balanceAfter` to `transactions` to track running ledger balances.
* **Version 5**: Added `bankConnectionId` to `sms_messages` to ensure complete cleanup and de-duplication on card removals.
