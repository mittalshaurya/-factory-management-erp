# Technical proof-of-concept report — 2026-12-14

## Status

**Partial pass.** The backend/API prototype passes all eight automated tests and a real Uvicorn loopback smoke test. The PostgreSQL server and Flutter client portions remain unverified because the required runtimes are not available in the execution environment.

This is a technical experiment, not a production release, final architecture sign-off, production schema or database migration.

## Scope tested

1. FastAPI request validation and HTTP API behaviour.
2. SQLAlchemy ORM persistence and retrieval through the API.
3. Idempotency for retried event submissions.
4. Compilation of a minimal generic POC table to PostgreSQL DDL.
5. Uvicorn loopback HTTP serving.

The experiment uses only a generic `poc_sync_event` table in an in-memory SQLite database. It is disposable and contains no factory-specific entities or real operational data.

## Environment observed

| Component | Observed version / status |
| --- | --- |
| OS | Debian GNU/Linux 13 (trixie) |
| Python | 3.13.5 |
| FastAPI | 0.128.2 |
| Uvicorn | 0.48.0 |
| SQLAlchemy | 2.0.50 |
| Pydantic | 2.13.5 |
| pytest | 9.0.2 |
| HTTPX | 0.28.1 |
| psycopg / asyncpg | Not installed |
| PostgreSQL server | Not installed; `pg_config` / libpq development files report 17.11 only |
| Flutter / Dart | Not installed |
| Docker / Podman | Not installed |

An attempt to refresh Debian package indexes timed out because the configured Debian package endpoints were unreachable. No system packages were installed. There is also no local Windows or Android build target in this environment.

## Results

| Check | Result | Evidence |
| --- | --- | --- |
| FastAPI health route executes a DB probe | Pass | Automated test |
| API creates and reads a record using SQLAlchemy | Pass | Automated test |
| Repeated event with the same idempotency key and same payload is not duplicated | Pass | Automated test |
| Reuse of the same key with a different payload is rejected with HTTP 409 | Pass | Automated test |
| Unexpected/invalid request values are rejected | Pass | Automated tests |
| PostgreSQL dialect emits table, uniqueness, JSON and timezone-aware timestamp DDL | Pass (compile only) | Automated test; no PostgreSQL server involved |
| Real Uvicorn loopback request | Pass | Started the app on 127.0.0.1:8765; GET health, POST insert and idempotent POST retry succeeded through HTTPX |
| PostgreSQL connection, migration, transactions, locking and rollback under server load | Not tested | PostgreSQL server/driver unavailable |
| Windows and Android Flutter builds | Not tested | Flutter/Dart SDK unavailable |
| Factory printer, scanner and offline encrypted local storage behaviour | Not tested | Hardware/Flutter plugin tests unavailable |

## Additional verification

- `python -m pytest -q tests/poc/test_api_database_roundtrip.py`: **8 passed**.
- `python -m compileall -q apps/api/poc tests/poc`: passed.
- Uvicorn loopback smoke test: health returned HTTP 200, first event insert returned HTTP 201, and a same-key retry returned HTTP 200 with `replayed=true`.
- `git diff --cached --check`: passed. Relative Markdown links all resolve. Secret-pattern scan of the new POC files: clean.

## Design observations

- FastAPI with SQLAlchemy is a workable API/persistence boundary for a small proof. FastAPI's own testing guidance uses `TestClient` with pytest and HTTPX.
- The API prototype has the backend own its SQLAlchemy session; client requests do not receive database credentials or connect to the database directly.
- The idempotency-key experiment provides a basic duplicate-submission guard. Production offline sync still needs event identity, authorization, ordering, conflict policy, retries, audit records and concurrency tests before this pattern is adopted.
- Current SQLAlchemy 2.1 documentation states that psycopg 3 is the default PostgreSQL driver for the generic PostgreSQL URL and provides both synchronous and asyncio modes. Use an explicit driver in connection URLs so a library upgrade cannot silently change the selected DBAPI.
- PostgreSQL 19.0 was released on 2026-11-19. PostgreSQL 18.7 is also currently supported. For an initial real-server POC, PostgreSQL 18.7 is the more conservative validation target; run a compatibility check against 19 before selecting a major version. This is a recommendation, not an approved production version choice.
- Official Flutter supported-platform documentation lists Windows 10/11 and Android 24–37 for Flutter 3.50, so the product's required client targets are within Flutter's supported platform range. That does not prove the factory's specific plugins work.
- The `mobile_scanner` package currently lists Android support but no Windows support. Windows QR input should therefore be tested using the actual USB/HID scanner hardware (keyboard-wedge input) or a separately validated Windows camera plugin; do not assume the Android camera package covers Windows.
- The `printing` package lists both Android and Windows support for document generation/printing. Real printer drivers, paper sizes, labels, margins, multi-copy behaviour and factory printer models still require physical testing.
- The `sqlite3` Dart package lists Android and Windows native binaries and optional SQLCipher / SQLite3MultipleCiphers encryption paths. A local offline outbox using Drift/SQLite is a candidate for validation, not yet an adopted design. Encryption, key storage, corruption recovery and safe synchronisation need proof.

## Recommendation

Keep the approved working direction unchanged: PostgreSQL, Python/FastAPI and installed Flutter Windows/Android clients. The current results do not justify switching to MySQL or changing the client framework.

Before locking versions or creating production schemas, complete these gates on suitable build/test machines:

1. PostgreSQL 18.7 server + psycopg 3 + SQLAlchemy 2.1.x: migrations, transaction rollback, unique constraints, concurrent duplicate events, isolation/locking and backup/restore.
2. Flutter 3.50 on Windows 11 and Android: clean build, signed/package install, login/security storage, offline queue, reconnect/idempotency and Hindi/English UI.
3. Actual devices: camera scan on Android; USB/HID scanner on Windows; QR/barcode quality and duplicate handling.
4. Actual printers: print all Quality forms and challans at correct dimensions, margins, orientation, scaling and copies on both client platforms.
5. Recovery/security: encrypted local data, key management, server restart, interrupted sync, backup restore and access revocation.

Do not mark this POC complete until those environment-dependent gates are executed and evidenced.

## Sources checked on 2026-12-14

- PostgreSQL version policy and supported releases: https://www.postgresql.org/support/versioning/
- PostgreSQL 19 release notes: https://www.postgresql.org/docs/current/release.html
- FastAPI testing guide: https://fastapi.tiangolo.com/tutorial/testing/
- SQLAlchemy 2.1 release/download status: https://www.sqlalchemy.org/download.html
- SQLAlchemy PostgreSQL dialect / psycopg 3: https://docs.sqlalchemy.org/en/21/dialects/postgresql.html
- Flutter supported platforms: https://docs.flutter.dev/reference/supported-platforms
- `mobile_scanner` platform matrix: https://pub.dev/packages/mobile_scanner
- `printing` platform matrix: https://pub.dev/packages/printing
- Dart `sqlite3` platform/encryption information: https://pub.dev/packages/sqlite3
