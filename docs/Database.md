# Database Design

PostgreSQL, hosted on Supabase. This document lists the tables, their columns, the rules the database enforces, and the indexes to start with.

> **Status:** starting design. Change it as you learn, and keep this file in sync with your migrations.

## Overview

```
companies 1 ──< applications >── 1 cv_versions
                    │
                    1
                    │
                    ^
             status_history
```

- A **company** can have many **applications** (e.g. two roles at one company).
- A **CV version** can be used by many applications.
- Every status change on an application adds a row to **status_history**, so you keep the whole journey and not just the current state.

## Tables

### `companies`

| Column     | Type        | Constraints             | Notes                       |
| ---------- | ----------- | ----------------------- | --------------------------- |
| id         | bigint      | PK, identity            |                             |
| name       | text        | NOT NULL, UNIQUE        |                             |
| location   | text        |                         | e.g. Johannesburg, hybrid   |
| notes      | text        |                         | What you learned about them |
| created_at | timestamptz | NOT NULL, default now() |                             |

### `cv_versions`

| Column      | Type        | Constraints             | Notes                                            |
| ----------- | ----------- | ----------------------- | ------------------------------------------------ |
| id          | bigint      | PK, identity            |                                                  |
| name        | text        | NOT NULL, UNIQUE        | e.g. `FullStack`, `JavaBackend`, `Flutter` |
| description | text        |                         | One-line changelog: what differs in this version |
| created_at  | timestamptz | NOT NULL, default now() |                                                  |

### `applications`

| Column         | Type        | Constraints                   | Notes                        |
| -------------- | ----------- | ----------------------------- | ---------------------------- |
| id             | bigint      | PK, identity                  |                              |
| company_id     | bigint      | NOT NULL, FK → companies(id) |                              |
| cv_version_id  | bigint      | FK → cv_versions(id)         | Nullable until you pick a CV |
| role_title     | text        | NOT NULL                      |                              |
| track          | text        | NOT NULL, CHECK (see below)   |                              |
| tier           | char(1)     | CHECK in ('A','B','C')        |                              |
| fit_score      | smallint    | CHECK between 0 and 10        |                              |
| status         | text        | NOT NULL, CHECK (see below)   | Current status               |
| date_applied   | date        |                               |                              |
| follow_up_date | date        |                               |                              |
| contact_person | text        |                               |                              |
| notes          | text        |                               |                              |
| created_at     | timestamptz | NOT NULL, default now()       |                              |
| updated_at     | timestamptz | NOT NULL, default now()       |                              |

**Allowed `status` values:** Researching, Applied, Followed up, Screening call, Interview, Technical test, Offer, Rejected, Ghosted, Withdrawn

**Allowed `track` values:** Full-stack, Mobile, Backend, DevOps, Data, QA, Other

### `status_history`

| Column         | Type        | Constraints                                        | Notes                            |
| -------------- | ----------- | -------------------------------------------------- | -------------------------------- |
| id             | bigint      | PK, identity                                       |                                  |
| application_id | bigint      | NOT NULL, FK → applications(id) ON DELETE CASCADE |                                  |
| status         | text        | NOT NULL                                           | The status it moved **to** |
| changed_at     | timestamptz | NOT NULL, default now()                            |                                  |
| note           | text        |                                                    | Optional reason                  |

## Starting SQL

A starting point for your first migration. Adjust as needed.

```sql
create table companies (
  id         bigint generated always as identity primary key,
  name       text not null unique,
  location   text,
  notes      text,
  created_at timestamptz not null default now()
);

create table cv_versions (
  id          bigint generated always as identity primary key,
  name        text not null unique,
  description text,
  created_at  timestamptz not null default now()
);

create table applications (
  id             bigint generated always as identity primary key,
  company_id     bigint not null references companies(id),
  cv_version_id  bigint references cv_versions(id),
  role_title     text not null,
  track          text not null check (track in
                   ('Full-stack','Mobile','Backend','DevOps','Data','QA','Other')),
  tier           char(1) check (tier in ('A','B','C')),
  fit_score      smallint check (fit_score between 0 and 10),
  status         text not null check (status in
                   ('Researching','Applied','Followed up','Screening call','Interview',
                    'Technical test','Offer','Rejected','Ghosted','Withdrawn')),
  date_applied   date,
  follow_up_date date,
  contact_person text,
  notes          text,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create table status_history (
  id             bigint generated always as identity primary key,
  application_id bigint not null references applications(id) on delete cascade,
  status         text not null,
  changed_at     timestamptz not null default now(),
  note           text
);
```

## Indexes

Foreign keys are not indexed automatically in PostgreSQL. Start with:

```sql
create index idx_applications_company    on applications(company_id);
create index idx_applications_cv_version on applications(cv_version_id);
create index idx_applications_status     on applications(status);
create index idx_status_history_app_time on status_history(application_id, changed_at);
```

Then add or drop indexes based on evidence: run `EXPLAIN ANALYZE` on your reporting queries with realistic amounts of sample data, and note in this file which index helped and why. That write-up is worth keeping.

## Business rules (enforced in the service layer, covered by tests)

- Changing an application's status also inserts a `status_history` row (do both in one transaction).
- `Rejected`, `Withdrawn` and `Ghosted` are end states. Leaving one requires an explicit reopen.
- "Got a response" means the application reached Screening call, Interview, Technical test, Offer, or Rejected. Reporting queries use this definition.

## Supabase notes

- Supabase is standard PostgreSQL, so everything above runs as is.
- Your Spring Boot app connects through a normal JDBC connection. Copy the connection details from your Supabase project's connection settings, and check which connection mode (direct or pooler) works from your network, since this has changed over time.
- Tables created through Supabase can be exposed through its auto-generated REST API. Since only your backend should talk to the database, enable Row Level Security on each table (with no policies) so nothing is reachable through that API by accident.
- Never commit the database password. Use environment variables.

## Migrations

Keep schema changes as versioned SQL files (for example Flyway files in `src/main/resources/db/migration`) rather than editing tables by hand in the Supabase dashboard, so the repo can rebuild the database from scratc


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
