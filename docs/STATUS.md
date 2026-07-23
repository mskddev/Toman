# Toman - Application Status & Roadmap

This document outlines the current state of the **Toman** application, detailing what has been implemented so far, the design system, the architecture, and the features that remain outstanding.

---

## 1. Current State of the App

Toman is built as a premium, offline-first personal finance manager utilizing a modular design system, a reactive local database, and clean Iranian bank message parsing.

### 🏛️ Architecture & Database
* **Offline-First Local Storage**: Powered by **Drift (SQLite)** for type-safe, reactive local storage. No external cloud sync or internet connection is required for core functionality.
* **Database Schema (`lib/database/tables/`)**:
  - `accounts`: Liquid stores of value (e.g. Bank Account, Cash Wallet).
  - `bank_connections`: Links connected bank configurations (e.g. `blu`, `saderat`).
  - `sms_messages`: Raw incoming alerts, parsing status, and metadata.
  - `transactions`: Movements of money (amount, balanceAfter, date, note) linked to accounts and bank connections.
* **Repositories**: Reactive streams for fetching current total balance and card-specific balances automatically.

### 📨 Automatic Import & Bank Parsers
* **Modular Parsers (`lib/features/banks/parsers/`)**:
  - `BluParser`: Normalizes Iranian digits and extracts deposit/withdrawal amounts and balances for Blu Bank SMS formats.
  - `SaderatParser`: Handles Kaf/Yeh normalization, Persian digit conversion, Rials-to-Tomans conversion (dividing by 10), and extracts amounts/balances for POS terminal purchases, Paya transfers, and card-to-card transfers.
* **SMS Sync Service**: Synchronously/asynchronously fetches the device's SMS inbox, matches messages with registered bank parsers, and inserts them into the database automatically.

### 🎨 UI/UX & Custom Utilities
* **Glassy Toast Notifications (`lib/core/utils/snackbar_utils.dart`)**:
  - **Vertical Stacking**: Multiple Toast notifications stack nicely from the top, animating up/down smoothly with `AnimatedPositioned`.
  - **Swipe-to-Dismiss**: Users can dismiss a Toast by swiping it left, right, or up.
  - **Bouncy Animations**: Slides down with a bouncy curve (`Curves.easeOutBack`) and fades out cleanly in place during dismissal.
  - **Status-Colored Themes**: Light/dark-adapted translucent backgrounds matching status states (emerald green for success, crimson red for error, amber orange for warning, theme blue for info).
  - **RTL Persian support**: Text runs RTL (`TextDirection.rtl`) ensuring Persian punctuation is correctly aligned on the left.
* **Total Balance Privacy Mode**: Main balance widget is interactive and centered. Tapping it toggles privacy mode, showing `*****` or the formatted Toman balance.
* **Bank Connections Dashboard**:
  - Displays a clean horizontal carousel of active bank connections.
  - A responsive "Connect Bank" ghost card opens a custom centered bottom action sheet to add new connections.
  - Tapping an active card opens a centered options menu to remove the card or view activities.

---

## 2. What Features Are Left?

While the core data importing and parsing works perfectly, several screens, flows, and options are either stubbed out or yet to be created:

### 📱 Core MVP Features (Pending UI/Logic)
1. **Recent Activity (Transaction List)**:
   - *Status*: **Placeholder Toast only** (`فعالیت‌های اخیر به‌زودی اضافه می‌شود!`).
   - *Requirement*: Needs a screen to show a history/list of parsed transactions for each bank connection.
2. **Multiple Accounts & Manual Transaction Input**:
   - *Status*: **Database schema supports it, but UI does not**.
   - *Requirement*: A form to manually add income/expenses/transfers for non-connected accounts (e.g. Cash Wallet) and a screen to view and manage these manual accounts.
3. **Monthly Dashboard Analytics**:
   - *Status*: **Not Implemented**.
   - *Requirement*: Use `fl_chart` to display monthly spending, income, and saving rates.
4. **Settings & Profile Menu**:
   - *Status*: **Not Implemented**.
   - *Requirement*: Profile page with light/dark theme switches, currency custom preferences, and backup settings.

### 🚀 Future Roadmap Features
These are planned features outlined in the product proposals (`docs/future/`):
* **Categories Tagging**: Organise income and spending into custom buckets (e.g. Food, Transport, Rent).
* **Budgets (`docs/future/BUDGETS.md`)**: Spending limits per category over weekly/monthly/yearly cycles.
* **Liabilities & Debt (`docs/future/LIABILITIES.md`)**: Obligations to and from other people (rent splits, loans) separate from standard expenses.
* **Assets**: Track non-liquid fluctuating assets like Gold, Crypto, or Real Estate.
* **Goals**: Savings targets with progress tracking and deadlines.
* **AI Financial Assistant**: On-device AI recommendations, spending predictions, and inflationary insights.
