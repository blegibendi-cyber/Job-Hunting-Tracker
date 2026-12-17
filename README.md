# Job Hunt Tracker API

A Spring Boot REST API for tracking job applications, built on PostgreSQL (hosted on Supabase). It records every application and every status change, and answers questions such as "which CV version gets the most replies?" with SQL.

<!-- Add after CI is set up: -->
<!-- ![CI](https://github.com/<your-username>/<repo>/actions/workflows/<workflow>.yml/badge.svg) -->

> **Status:** in development. See the [roadmap](#roadmap) for what works today.

## Why build this when I already have a spreadsheet?

I track my graduate job search in Google Sheets, and a spreadsheet is a perfectly good tracker. I built this on purpose for two reasons.

**1. It does things my sheet cannot.**

- **History, not just current state.** A sheet row only shows where an application is now. Here every status change is stored with a timestamp, so I can measure things like days from applying to first response.
- **Rules the data has to follow.** A sheet will accept any text in a status cell. Here statuses, tiers, tracks and fit scores are validated, and end states (Rejected, Ghosted, Withdrawn) cannot be quietly overwritten.
- **Reliable reporting.** Response rate per CV version or interviews per track are fragile in spreadsheet formulas. As SQL queries they are testable and repeatable.

**2. It is a deliberate learning project.** I wanted a project that forces real SQL (joins, aggregates, indexing), proper automated testing with CI, and a clean API, using data I care about and will actually use.

## Features

| Feature | Status |
|---|---|
| Companies and CV versions (CRUD) | Planned |
| Applications (CRUD, filters by status, tier, track) | Planned |
| Status changes with full history and transition rules | Planned |
| Follow-ups that are due | Planned |
| Reports: response rate by CV, applications per week, days to first response, interviews by track | Planned |
| React web frontend | Planned |

## Tech stack

- **Backend:** Java, Spring Boot
- **Database:** PostgreSQL on Supabase
- **Migrations:** Flyway (versioned SQL files)
- **Testing:** JUnit, integration tests against a real database
- **CI:** GitHub Actions
- **Frontend (planned):** React + TypeScript

## Documentation

| Document | What it covers |
|---|---|
| [docs/API.md](docs/API.md) | Every endpoint, request and response shapes, error format |
| [docs/DATABASE.md](docs/DATABASE.md) | Tables, constraints, indexes, business rules, Supabase notes |

## Data model at a glance

`companies` and `cv_versions` feed `applications`. Each status change on an application adds a row to `status_history`. Full details are in [docs/DATABASE.md](docs/DATABASE.md).

## Getting started

### Prerequisites

- Java 17 or newer (use the version your project is set to)
- A Supabase project (the free tier works)
- Maven or Gradle, depending on how the project is set up

### 1. Set up the database

1. Create a Supabase project.
2. Copy your database connection details from the project's connection settings.
3. Run the migrations (they run automatically on startup if Flyway is configured).

### 2. Configure environment variables

Never commit credentials. Set these in your shell or IDE run configuration:

| Variable | Example |
|---|---|
| `DB_URL` | `jdbc:postgresql://<host>:<port>/postgres` |
| `DB_USER` | your database user |
| `DB_PASSWORD` | your database password |

### 3. Run the application

```bash
./mvnw spring-boot:run
```

(Use `./gradlew bootRun` if the project uses Gradle.) The API is then available at `http://localhost:8080/api/v1`.

### 4. Run the tests

```bash
./mvnw test
```

## Project structure

```
src/main/java/...        controllers, services, repositories, entities
src/main/resources/
  db/migration/          Flyway SQL migrations
src/test/java/...        unit and integration tests
docs/                    API.md, DATABASE.md
```

Adjust this to match the real layout as it takes shape.

## Roadmap

- [ ] Core CRUD for companies, CV versions and applications
- [ ] Status changes with history
- [ ] Reporting queries
- [ ] Tests and CI badge
- [ ] Docker Compose for one-command startup
- [ ] React + TypeScript frontend
- [ ] Authentication
- [ ] Deployment

## What I learned

*Fill this in as you go: for example, which index you added and why, a query you rewrote, or a testing lesson. It's the part recruiters tend to read first.*

## Author

Blessing Gibendi ([LinkedIn](https://www.linkedin.com/in/)) · BSc Computer Science, University of Pretoria
