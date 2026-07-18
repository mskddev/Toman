# Flow / Toman — Future TODO

This file tracks planned work for the analytics system and related areas. Items are intentionally
not implemented yet. Each section describes the motivation and a rough approach so the work can be
picked up later without re-deriving context.

## General UX

- **Add date format toggle**
  Allow users to toggle between Jalali and Gregorian date formats throughout the app, including the calendar on the analytics page.

## Analytics Improvements

- **Reintroduce emergency fund analysis**
  The health score previously included an "emergency fund" component (25 points) that was removed
  during the analytics refactor because the app has no concept of assets or liabilities yet. Once
  assets/liabilities land, reintroduce the component and redistribute the score weights accordingly.
  See `lib/features/analytics/calculators/health_score_calculator.dart`.

- **Cached aggregations**
  `AnalyticsService` recomputes everything from the full transaction list on every change. Introduce
  incremental or cached aggregation so repeated recomputation is cheaper. Keep the calculator
  contracts stable while doing this.

- **Precomputed monthly summaries**
  Compute and persist per-month income/expense/category summaries (similar to
  `TransactionRepository.getMonthlySummary`) so long-range trends avoid re-scanning all history.

- **Move expensive calculations closer to the database layer**
  Several calculators re-iterate `List<Transaction>` in Dart. Where the query planner can do it, push
  sums/group-bys into Drift/SQLite (e.g. `getCategoryBreakdown`, `getDailyTotals` already do this).
  Keep the calculator models as the public API.

- **Background analytics computation**
  Investigate running `computeAnalytics` off the UI thread (isolate) or via `workmanager` for periodic
  pre-aggregation, especially as history grows.

## Intelligence / AI

- **AI-powered spending analysis**
  Generate plain-language insights beyond the current rule-based `InsightsCalculator` (recurring
  charges, anomalies, inflation impact). Start with deterministic heuristics, then layer models.

- **Local AI integrations**
  Explore on-device model providers with no server round-trip:
  - Apple Foundation Models (on-device, iOS/macOS)
  - Google Gemini Nano (on-device)
  - Other on-device / small models
  - Anthropic integrations (if/when an acceptable on-device or privacy-preserving path exists)
  Priority is keeping data local; any provider must run without exporting the user's financial data.

## Transaction Categorization

- **Add a transfer direction**
  Transactions between the user's own accounts should have a distinct `transfer` direction to
  distinguish them from income/expense. This affects category filtering and net worth calculations.

- **Detect transfers between the user's own accounts**
  When an income and an expense of the same amount appear nearby across two connected banks, suggest
  marking them as a transfer pair. Store a `transferId` to pair the two sides.

- **Suggest categories automatically based on previous choices**
  Learn from the user's past categorization. For a given sender/merchant (from SMS text), pre-select
  the most frequently used category and direction. Store the mapping in a lightweight lookup table.

- **Add custom categories**
  Allow users to create, edit, and delete categories beyond the built-in seed list. Need a category
  management screen and a way to disambiguate when parsing SMS text.

- **Add rule-based categorization**
  Let users define custom rules like "if the SMS contains 'دیجیکالا', set category to Shopping".
  Rules are evaluated in order; the first match wins.

- **Add bulk categorization tools**
  Multi-select transactions in the money tab and apply a direction and/or category to all selected
  at once. Useful for catching up after initial sync.

## Notes
- The `InsightsCalculator` in `lib/features/analytics/calculators/` is currently standalone (not yet
  wired into the service) and is the natural home for the AI-powered insight work above.
- Health score formula after the refactor: saving rate (max 35), expense consistency (max 30),
  income stability (max 35) = 100. Thresholds live in `health_score_calculator.dart`.
- The `direction` field on transactions (`income`/`expense`) is user-editable and drives the
  category picker filter. The `type` field (from the SMS parser) is preserved as the original
  source. Analytics currently uses the transaction `amount` sign, not `direction`, to classify
  income vs expense — this keeps analytics stable regardless of user edits.
