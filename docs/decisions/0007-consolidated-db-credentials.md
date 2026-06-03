# 0007 Consolidated DB Credentials

Date: 2026-06-03

## Status

Accepted

## Context

Setting separate passwords (`POSTGRES_PASSWORD` and `FORGEJO_DB_PASSWORD`) in the environment configuration led to a password authentication mismatch. When the passwords did not align, Forgejo failed to connect to the PostgreSQL database, blocking database initialization. Since the containerized setup initializes Postgres with a single superuser `forgejo` defined by `POSTGRES_USER`, Forgejo must connect using the password matching that user. Having two separate password environment variables provided no technical benefit and was highly prone to configuration errors.

## Decision

Consolidate database credentials in `.env` and `docker-compose.yml` to use a single environment variable: `FORGEJO_DB_PASSWORD`. Both the Postgres container password configuration and the Forgejo container connection passwd configuration now refer to `${FORGEJO_DB_PASSWORD}`.

## Alternatives Considered

1. Keep separate password environment variables. Rejected because it is highly prone to mismatches, especially in quick setup and dev environments.
2. Initialize Postgres with a separate `postgres` superuser and use a custom script to create a separate `forgejo` user. Rejected because it introduces unnecessary complexity when the current single-user setup is sufficient.

## Consequences

Positive:

- Eliminates password mismatch errors between Forgejo and Postgres.
- Simplifies environment configuration.
- Standardizes setup across environments.

Tradeoffs:

- Reduces flexibility if a multi-user Postgres setup is desired in the future, though this is not currently supported or needed.

## Follow-Up

- Ensure that any future database modifications or migrations align with the consolidated `FORGEJO_DB_PASSWORD` variable.
