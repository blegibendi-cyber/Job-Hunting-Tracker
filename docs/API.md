
# API Documentation

REST API for the Job Hunt Tracker. All requests and responses use JSON.

> **Status:** planned design. Mark each endpoint as implemented in the checklist at the bottom as you build it.

## Conventions

- **Base path:** `/api/v1`
- **Content type:** `application/json`
- **Dates:** `YYYY-MM-DD`. **Timestamps:** ISO 8601 (e.g. `2026-12-20T09:30:00Z`).
- **IDs:** integers.
- **Authentication:** none in v1 (single user, run locally). See the roadmap in the README.

### Error format

Every error returns the same shape:

```json
{
  "status": 400,
  "error": "Bad Request",
  "message": "fitScore must be between 0 and 10",
  "path": "/api/v1/applications"
}
```

| Code | Meaning                                                                   |
| ---- | ------------------------------------------------------------------------- |
| 200  | OK                                                                        |
| 201  | Created                                                                   |
| 204  | Deleted, no body                                                          |
| 400  | Invalid input                                                             |
| 404  | Resource not found                                                        |
| 409  | Conflict (e.g. duplicate name, or a status change the rules do not allow) |

### Pagination

List endpoints accept `page` (starting at 0) and `size` (default 20) and return:

```json
{
  "content": [ ... ],
  "page": 0,
  "size": 20,
  "totalElements": 42
}
```

---

## Companies

### `POST /companies`

```json
{ "name": "Ria", "location": "Johannesburg, hybrid", "notes": "Java role" }
```

Returns `201` with the created company (including `id`). `409` if the name already exists.

### `GET /companies`

Paginated list. Optional filter: `name` (partial match).

### `GET /companies/{id}`

Returns one company, or `404`.

### `PUT /companies/{id}`

Same body as create. Returns the updated company.

### `DELETE /companies/{id}`

`204` on success. `409` if the company still has applications.

---

## CV versions

Same shape as companies.

### `POST /cv-versions`

```json
{ "name": "JavaBackend", "description": "Leads with Java, OOP, testing" }
```

### `GET /cv-versions` · `GET /cv-versions/{id}` · `PUT /cv-versions/{id}` · `DELETE /cv-versions/{id}`

`DELETE` returns `409` if applications still use the version.

---

## Applications

### `POST /applications`

```json
{
  "companyId": 1,
  "cvVersionId": 2,
  "roleTitle": "Java Developer",
  "track": "Backend",
  "tier": "A",
  "fitScore": 8,
  "status": "Applied",
  "dateApplied": "2026-12-18",
  "followUpDate": "2026-12-28",
  "contactPerson": null,
  "notes": "Hybrid, Johannesburg"
}
```

Returns `201` with the created application. Also writes the first `status_history` row.

**Validation:** `companyId`, `roleTitle`, `track`, `status` required. `fitScore` 0 to 10. `tier` one of A, B, C. `status` and `track` must be from the allowed lists in `DATABASE.md`.

### `GET /applications`

Paginated list, newest first.

| Query parameter                 | Example        | Notes                         |
| ------------------------------- | -------------- | ----------------------------- |
| `status`                      | `Applied`    |                               |
| `tier`                        | `A`          |                               |
| `track`                       | `Backend`    |                               |
| `companyId`                   | `1`          |                               |
| `cvVersionId`                 | `2`          |                               |
| `appliedFrom` / `appliedTo` | `2026-12-01` | Date range on `dateApplied` |

### `GET /applications/{id}`

Returns one application with company and CV version names included.

### `PUT /applications/{id}`

Updates details (everything except status; use the status endpoint for that).

### `DELETE /applications/{id}`

`204`. Its status history is deleted with it.

### `POST /applications/{id}/status`

Changes the status and records it in history.

```json
{ "status": "Interview", "note": "Panel on Zoom, Thursday", "reopen": false }
```

**Rules:**

- `Rejected`, `Withdrawn` and `Ghosted` are end states. Moving out of one requires `"reopen": true`, otherwise `409`.
- The status update and the history row happen in one transaction.

Returns the updated application.

### `GET /applications/{id}/history`

```json
[
  { "status": "Applied",   "changedAt": "2026-12-18T10:00:00Z", "note": null },
  { "status": "Interview", "changedAt": "2026-12-30T08:15:00Z", "note": "Panel on Zoom, Thursday" }
]
```

---

## Follow-ups

### `GET /followups/due`

Applications whose `followUpDate` is today or earlier and whose status is `Applied` or `Followed up`.

Optional: `asOf=YYYY-MM-DD` (defaults to today). This also makes the endpoint easy to test.

---

## Reports

Read-only endpoints backed by hand-written SQL. A "response" means the application reached Screening call, Interview, Technical test, Offer, or Rejected.

### `GET /reports/response-rate-by-cv`

```json
[
  { "cvVersion": "JavaBackend", "applications": 10, "responses": 3, "responseRate": 0.30 }
]
```

### `GET /reports/applications-per-week`

Optional: `from`, `to`.

```json
[
  { "weekStart": "2026-12-14", "tierA": 2, "tierB": 4, "tierC": 1 }
]
```

### `GET /reports/days-to-first-response`

Optional: `groupBy=company|track` (default `track`).

```json
[
  { "group": "Backend", "averageDays": 9.5, "applicationsWithResponse": 4 }
]
```

### `GET /reports/interviews-by-track`

```json
[
  { "track": "Backend", "applications": 12, "interviews": 3, "interviewRate": 0.25 }
]
```

---

## Implementation checklist

- [ ] Companies CRUD
- [ ] CV versions CRUD
- [ ] Applications CRUD + filters
- [ ] Status change + history
- [ ] Follow-ups due
- [ ] Report: response rate by CV
- [ ] Report: applications per week
- [ ] Report: days to first response
- [ ] Report: interviews by track
