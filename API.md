# X Credit Union Mock REST API

Base URL: `https://api.xcu.test`

The iOS app talks to this host through `URLSession`. In the prototype, `MockURLProtocol` intercepts requests in-process. To use a real vendor sandbox later: remove the protocol from the session configuration, change `APIConfig.baseURL`, and keep these paths.

All money fields are **integer cents**. Never send floating-point currency.

Authorization: `Authorization: Bearer <sessionToken>` on every route except login, mfa, enroll, and forgot-password.

## Auth

### POST /auth/login

Body: `{ "username": "string", "password": "string" }`

- 200: `{ "challengeId": "string", "maskedDestination": "•••-••-1234" }`
- 401: `{ "error": "invalid_credentials" }`

Does not issue a session. Password is never logged.

### POST /auth/mfa

Body: `{ "challengeId": "string", "code": "string" }`

- 200: `{ "token": "string", "member": Member }`
- 401: `{ "error": "invalid_code" }`

### POST /auth/enroll

Body: `{ "fullName": "string", "username": "string", "password": "string", "eligibility": "police"|"fire"|"medical"|"family" }`

- 200: `{ "challengeId": "string", "maskedDestination": "string" }` then continue with MFA
- 409: username taken

### POST /auth/forgot

Body: `{ "username": "string" }`

Always 200 `{ "ok": true, "demoCode": "string" }` (demo only; do not leak existence of usernames in production).

### POST /auth/logout

- 204

## Member & accounts

### GET /member

- 200: `Member`

### GET /accounts

- 200: `{ "accounts": Account[] }`

### PATCH /accounts/order

Body: `{ "ids": "string[]" }`

### GET /accounts/{id}/transactions

- 200: `{ "transactions": Transaction[] }`

## Transfers

### GET /transfers

- 200: `{ "transfers": Transfer[] }`

### POST /transfers

Body:

```
{
  "fromAccountId": "string",
  "toAccountId": "string?",          // internal, loan, or investment
  "toExternalAccountId": "string?",  // ACH
  "toMemberNumber": "string?",       // member-to-member
  "amountCents": 0,
  "memo": "string?",
  "scheduledOn": "YYYY-MM-DD?"
}
```

- 200: `{ "transfer": Transfer, "confirmation": "string" }`
- 400: validation error `{ "error": "string" }`

### GET /external-accounts

### POST /external-accounts

Body: `{ "nickname": "string", "routingNumber": "string", "accountNumber": "string", "accountType": "checking"|"savings" }`

Returns unverified account plus two micro-deposit amounts **only in this demo** (`demoMicroCents`).

### POST /external-accounts/{id}/verify

Body: `{ "amount1Cents": 0, "amount2Cents": 0 }`

## Deposits

### GET /deposits

### POST /deposits

Body: `{ "accountId": "string", "amountCents": 0, "frontImageBase64": "string", "backImageBase64": "string" }`

## Bills

### GET /payees

### POST /payees

### POST /bills

Body: `{ "payeeId": "string", "fromAccountId": "string", "amountCents": 0, "sendOn": "YYYY-MM-DD?" }`

### GET /bills

## Cards, travel, messages, documents

### GET /cards

### POST /cards/{id}/freeze  Body: `{ "frozen": true }`

### POST /cards/{id}/replace

### POST /travel-notices

Body: `{ "destinations": "string", "startDate": "YYYY-MM-DD", "endDate": "YYYY-MM-DD", "cardIds": "string[]" }`

### GET /inbox

### POST /inbox/{id}/read

### GET /documents

### GET /documents/{id}  → `{ "filename": "string", "pdfBase64": "string" }`

### POST /messages

Body: `{ "subject": "string", "body": "string" }`

## Applications & settings

### POST /applications/share

### POST /applications/loan

### POST /applications/invest

Each returns `{ "confirmation": "string", "status": "submitted_demo" }`.

### GET /settings

### PATCH /settings

Body may include `hideBalances`, `overdraftEnabled`, `sessionTimeoutSeconds`, `alertPreferences`.

## Resource shapes

```
Member { id, fullName, username, memberNumber, phoneMasked, eligibility }
Account { id, name, kind, shareId, maskedNumber, balanceCents, availableCents, group, icon }
Transaction { id, accountId, postedOn, amountCents, name, pending, type }
Transfer { id, fromLabel, toLabel, amountCents, status, confirmation, createdOn, scheduledOn }
```

## Demo credentials (pitch only)

- Username: `arivera`
- Password: `Demo-2026`
- MFA code is shown on the MFA screen (never log it).
