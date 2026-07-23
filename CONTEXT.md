# Toman

A personal finance application featuring offline-first tracking, automatic bank message import, asset monitoring, and financial goal planning.

## Language

**Account**:
A liquid, transactional monetary store containing a flat balance (e.g., Bank Account, Cash Wallet, Digital Wallet).
_Avoid_: Asset, bank, wallet

**Asset**:
A non-liquid store of value or physical/digital item owned by a user whose valuation can fluctuate (e.g., Gold, Real Estate, Crypto, Electronics).
_Avoid_: Account, property, item

**Transaction**:
A record of money movement associated with an Account, representing income, expense, or transfer.
_Avoid_: Bill, purchase, movement, log

**Transfer**:
A paired set of Transactions (one outflow, one inflow) sharing a common transfer identifier, representing money moved between a user's own Accounts.
_Avoid_: Exchange, swap

**Category**:

A classification tag used to organize Transactions.
_Avoid_: Tag, label

**Goal**:
A financial target or objective with a deadline and progress tracking.
_Avoid_: Target, dream

**Bank Message**:
A raw financial alert received from a bank or banking app, stored and parsed exclusively on the client.
_Avoid_: SMS, notification

**Base Currency**:
The primary currency (defaulting to Toman/IRT) in which all financial summaries and Net Worth valuations are calculated and displayed.
_Avoid_: Main currency, default currency

**Exchange Rate**:
The conversion value used to translate non-base currencies (e.g., USD, Gold) into the Base Currency for valuation purposes.
_Avoid_: Conversion rate

