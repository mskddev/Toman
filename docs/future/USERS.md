# Future: Users & Authentication

## Overview

Toman v1 operates entirely offline with no user authentication. The Users table and auth system are reserved for a future backend that enables multi-device sync and cloud backup.

---

## users

Stores user accounts and global currency preferences.

- `id` (UUID / Primary Key)
- `name` (String)
- `email` (String, Unique)
- `password` (String, Hashed)
- `base_currency` (String, Default: `IRT` for Toman)
- `created_at` (Timestamp)
- `updated_at` (Timestamp)

---

## Authentication Endpoints

### POST `/auth/register`
Creates a new user profile.

### POST `/auth/login`
Authenticates a user and returns a token.

---

## Future Considerations

- Multi-device sync requires user accounts.
- Cloud backup requires authentication.
- Shared budgets and household finances require user relationships.
