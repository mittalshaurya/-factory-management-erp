from __future__ import annotations

from collections.abc import Iterator

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.dialects import postgresql
from sqlalchemy.pool import StaticPool
from sqlalchemy.schema import CreateTable

from apps.api.poc.main import Base, PocSyncEvent, create_app


@pytest.fixture()
def client() -> Iterator[TestClient]:
    # Disposable in-memory database; no file or factory data is retained.
    engine = create_engine(
        "sqlite+pysqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    app = create_app(engine)
    with TestClient(app) as test_client:
        yield test_client
    Base.metadata.drop_all(engine)
    engine.dispose()


def test_health_endpoint_checks_database_connection(client: TestClient) -> None:
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok", "database": "reachable"}


def test_event_is_persisted_and_retrievable_through_api(client: TestClient) -> None:
    created = client.post(
        "/poc/events",
        headers={"Idempotency-Key": "event-001"},
        json={"event_type": "TEST_CAPTURE", "payload": {"source": "poc", "count": 3}},
    )

    assert created.status_code == 201
    event_id = created.json()["id"]

    retrieved = client.get(f"/poc/events/{event_id}")
    assert retrieved.status_code == 200
    assert retrieved.json()["event_type"] == "TEST_CAPTURE"
    assert retrieved.json()["payload"] == {"source": "poc", "count": 3}


def test_same_idempotency_key_and_payload_does_not_duplicate_event(client: TestClient) -> None:
    headers = {"Idempotency-Key": "event-002"}
    body = {"event_type": "TEST_CAPTURE", "payload": {"count": 2}}

    first = client.post("/poc/events", headers=headers, json=body)
    retry = client.post("/poc/events", headers=headers, json=body)

    assert first.status_code == 201
    assert retry.status_code == 200
    assert retry.json()["id"] == first.json()["id"]
    assert retry.json()["replayed"] is True


def test_reusing_idempotency_key_for_different_payload_is_rejected(client: TestClient) -> None:
    headers = {"Idempotency-Key": "event-003"}
    first = client.post(
        "/poc/events",
        headers=headers,
        json={"event_type": "TEST_CAPTURE", "payload": {"count": 2}},
    )
    conflict = client.post(
        "/poc/events",
        headers=headers,
        json={"event_type": "TEST_CAPTURE", "payload": {"count": 99}},
    )

    assert first.status_code == 201
    assert conflict.status_code == 409


def test_unexpected_request_fields_are_rejected(client: TestClient) -> None:
    response = client.post(
        "/poc/events",
        headers={"Idempotency-Key": "event-004"},
        json={"event_type": "TEST_CAPTURE", "payload": {}, "unreviewed": True},
    )

    assert response.status_code == 422


def test_poc_table_ddl_compiles_for_postgresql_dialect() -> None:
    ddl = str(CreateTable(PocSyncEvent.__table__).compile(dialect=postgresql.dialect()))

    assert 'CREATE TABLE poc_sync_event' in ddl
    assert 'UNIQUE (idempotency_key)' in ddl
    assert 'JSON' in ddl
    assert 'TIMESTAMP WITH TIME ZONE' in ddl


def test_unknown_event_returns_not_found(client: TestClient) -> None:
    response = client.get("/poc/events/999999")

    assert response.status_code == 404


def test_event_type_must_be_uppercase_code(client: TestClient) -> None:
    response = client.post(
        "/poc/events",
        headers={"Idempotency-Key": "event-005"},
        json={"event_type": "Quality report", "payload": {}},
    )

    assert response.status_code == 422
