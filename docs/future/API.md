# Toman - API Endpoints Documentation

## General Config
- **Base URL**: `/api/v1`
- **Headers**:
  - `Accept: application/json`
  - `Authorization: Bearer <token>`

---

## Authentication

### POST `/auth/register`
Creates a new user profile.
- **Request Body**:
  ```json
  {
    "name": "Jane Doe",
    "email": "jane@example.com",
    "password": "securepassword123",
    "base_currency": "IRT"
  }
  ```
- **Response (201 Created)**:
  ```json
  {
    "token": "1|abc123xyz...",
    "user": {
      "id": "u-uuid-12345",
      "name": "Jane Doe",
      "email": "jane@example.com",
      "base_currency": "IRT"
    }
  }
  ```

### POST `/auth/login`
Authenticates a user.
- **Request Body**:
  ```json
  {
    "email": "jane@example.com",
    "password": "securepassword123"
  }
  ```

---

## Synchronization API

### POST `/sync`
The main endpoint used by the Flutter client to sync pending changes.
- **Request Body**:
  ```json
  {
    "changes": [
      {
        "table": "accounts",
        "action": "upsert",
        "data": {
          "id": "acc-uuid-1",
          "name": "Mellat Card",
          "type": "bank",
          "currency": "IRT",
          "balance": 15000000.00
        }
      },
      {
        "table": "transactions",
        "action": "upsert",
        "data": {
          "id": "tx-uuid-1",
          "account_id": "acc-uuid-1",
          "type": "expense",
          "amount": -50000.00,
          "currency": "IRT",
          "description": "Bakery",
          "source": "manual",
          "transaction_date": "2026-07-09T12:00:00Z"
        }
      }
    ]
  }
  ```
- **Response (200 OK)**:
  ```json
  {
    "success": true,
    "synced_ids": ["acc-uuid-1", "tx-uuid-1"]
  }
  ```

---

## Dashboard Analytics

### GET `/dashboard/summary`
Returns calculations in the user's Base Currency.
- **Response (200 OK)**:
  ```json
  {
    "base_currency": "IRT",
    "net_worth": 80000000.00,
    "monthly_income": 25000000.00,
    "monthly_expense": 12000000.00,
    "savings_rate_percentage": 52
  }
  ```
