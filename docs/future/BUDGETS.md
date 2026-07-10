# Future Feature Proposal: Budgets

## Overview

Budgets are spending limits set per category over a defined period. Unlike Goals (saving toward a target), budgets constrain how much you spend.

Examples:

- Limit Food spending to 3,000,000 toman per month.
- Cap Entertainment at 1,000,000 toman monthly.
- Set an annual Transportation budget.

---

## Budget Model

A budget consists of a total spending cap and optional per-category allocations.

### budgets
- `id` (UUID / Primary Key)
- `name` (String, e.g., "Monthly Living")
- `total_amount` (Decimal)
- `period` (Enum: `weekly`, `monthly`, `yearly`)
- `start_date` (Timestamp)
- `end_date` (Timestamp, Nullable)
- `currency` (String)
- `created_at` (Timestamp)
- `updated_at` (Timestamp)

### budget_items
- `id` (UUID / Primary Key)
- `budget_id` (UUID / Foreign Key -> `budgets.id`)
- `category_id` (UUID / Foreign Key -> `categories.id`)
- `allocated_amount` (Decimal)
- `spent_amount` (Decimal)
- `created_at` (Timestamp)
- `updated_at` (Timestamp)

---

## Planned Behavior

- Track spending against budget in real time.
- Show progress bars per category.
- Send alerts when approaching or exceeding limits.
- Roll over unspent amounts (optional, per budget).
- Reset at the start of each period.
