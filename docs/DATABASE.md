# Flow - Database Schema Documentation

## Overview

Flow uses a relational database model with Drift (SQLite) as the local database layer. All tables exist **only** on the client device. There is no backend database in version 1.

---

## Schema Overview

```
Accounts (Bank, Cash, Digital Wallet)
  └── Transactions (Income, Expense, Transfer)
Bank Messages (Parsed bank alerts)

[Reserved for Future Use]
  ├── Categories
  ├── Assets
  └── Goals
```

---

## Tables

### accounts

Represents places where liquid money exists.

- `id` (UUID / Primary Key)
- `name` (String, e.g., "Mellat Card", "Pocket Cash")
- `type` (Enum: `bank`, `cash`, `wallet`)
- `currency` (String, e.g., `IRT`, `USD`, `EUR`)
- `balance` (Decimal)
- `created_at` (Timestamp)
- `updated_at` (Timestamp)

### transactions

Represents money movement. Every transaction belongs to exactly one account.

- `id` (UUID / Primary Key)
- `account_id` (UUID / Foreign Key -> `accounts.id`)
- `type` (Enum: `income`, `expense`, `transfer`)
- `amount` (Decimal, negative for outflows, positive for inflows)
- `currency` (String)
- `description` (String)
- `source` (Enum: `manual`, `bank_message`)
- `transfer_id` (UUID, Nullable) — Links paired transfer transactions.
- `transaction_date` (Timestamp)
- `created_at` (Timestamp)
- `updated_at` (Timestamp)

#### Modeling Transfers

A fund transfer from Account A (USD) to Account B (Toman) is represented as two rows in the `transactions` table:

1. **Source Transaction**: Type `transfer`, Account A ID, negative amount in USD, with `transfer_id = UUID-X`.
2. **Destination Transaction**: Type `transfer`, Account B ID, positive amount in Toman, with `transfer_id = UUID-X`.

### bank_messages

Stores raw bank messages and their local parsing status.

- `id` (UUID / Primary Key)
- `sender` (String, e.g., "9820004")
- `message` (Text, raw content of the message)
- `parsed_amount` (Decimal)
- `parsed_type` (Enum: `income`, `expense`)
- `status` (Enum: `pending`, `confirmed`, `rejected`)
- `created_at` (Timestamp)

---

## Reserved Tables (Future Use)

The following tables are defined in the schema but reserved for future versions. Their columns are not yet finalized.

### categories (future)

Will organize transactions into user-defined buckets.

### assets (future)

Will track non-liquid wealth items with fluctuating valuation.

### goals (future)

Will track saving targets with deadlines and progress.
