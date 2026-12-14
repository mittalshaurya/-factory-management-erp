# FastAPI / SQLAlchemy technical POC

**Status:** disposable experiment only. This is not production ERP code and does not define an approved factory data schema.

## What it checks

- FastAPI request validation and API-only access to the injected persistence layer.
- SQLAlchemy insert/read/commit behaviour against a throwaway in-memory SQLite database.
- Idempotent retry handling using a unique event key, including rejection of a key reused with a different payload.
- PostgreSQL dialect DDL compilation for the generic POC model.
- A real loopback HTTP request path through Uvicorn.

## Run the tests

From the repository root, in an environment with FastAPI, SQLAlchemy, Pydantic, pytest and HTTPX installed:

```bash
python -m pytest -q tests/poc/test_api_database_roundtrip.py
```

## Run the disposable HTTP demo

```bash
python -m apps.api.poc.run_demo
```

The demo binds only to `127.0.0.1:8765` and stores data only in process memory. It creates one generic `poc_sync_event` table in that disposable database. Do not point this demo at a production database or enter real factory/employee/customer data.

## Important limits

SQLite is used only because this validation environment has no PostgreSQL server and cannot reach its OS package repository. PostgreSQL DDL compilation does not prove PostgreSQL runtime compatibility, transaction behaviour, locking, isolation or performance. No psycopg driver is installed here. Flutter/Dart are also unavailable, so neither Windows nor Android packaging, QR/camera integration, offline local-storage encryption or printer integration has been built or tested.

See [the full POC report](../../../docs/testing/technical-poc-report.md) for environment details, findings and remaining gates.
