"""Small, disposable FastAPI + SQLAlchemy proof of concept.

This module intentionally defines only a generic sync-event test table. It is
not the factory ERP production schema and must not be used with live data.
"""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any, Generator

from fastapi import Depends, FastAPI, Header, HTTPException, Response
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import (
    JSON,
    CheckConstraint,
    DateTime,
    Integer,
    String,
    create_engine,
    select,
    text,
)
from sqlalchemy.engine import Engine
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column, sessionmaker


class Base(DeclarativeBase):
    """Metadata for the disposable POC table only."""


class PocSyncEvent(Base):
    """Generic event record used to test API/database round-tripping."""

    __tablename__ = "poc_sync_event"
    __table_args__ = (
        CheckConstraint("length(event_type) > 0", name="ck_poc_sync_event_type_nonempty"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    idempotency_key: Mapped[str] = mapped_column(String(128), nullable=False, unique=True)
    event_type: Mapped[str] = mapped_column(String(64), nullable=False)
    payload: Mapped[dict[str, Any]] = mapped_column(JSON, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc)
    )


class EventInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    event_type: str = Field(min_length=1, max_length=64, pattern=r"^[A-Z][A-Z0-9_]{0,63}$")
    payload: dict[str, Any] = Field(default_factory=dict)


def _event_response(event: PocSyncEvent, *, replayed: bool) -> dict[str, Any]:
    return {
        "id": event.id,
        "idempotency_key": event.idempotency_key,
        "event_type": event.event_type,
        "payload": event.payload,
        "created_at": event.created_at.isoformat(),
        "replayed": replayed,
    }


def create_app(engine: Engine) -> FastAPI:
    """Build the POC API around an explicitly injected database engine.

    The function does not create tables automatically. The caller must
    initialise the disposable POC metadata on a throwaway test database.
    """

    app = FastAPI(title="Factory ERP API POC", version="0.0.1")
    session_factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def get_session() -> Generator[Session, None, None]:
        with session_factory() as session:
            yield session

    @app.get("/health")
    def health() -> dict[str, str]:
        try:
            with engine.connect() as connection:
                connection.execute(text("SELECT 1"))
        except SQLAlchemyError as exc:
            raise HTTPException(status_code=503, detail="Database unavailable") from exc
        return {"status": "ok", "database": "reachable"}

    @app.post("/poc/events")
    def create_event(
        body: EventInput,
        response: Response,
        idempotency_key: str = Header(alias="Idempotency-Key", min_length=1, max_length=128),
        session: Session = Depends(get_session),
    ) -> dict[str, Any]:
        existing = session.scalar(
            select(PocSyncEvent).where(PocSyncEvent.idempotency_key == idempotency_key)
        )
        if existing is not None:
            if existing.event_type != body.event_type or existing.payload != body.payload:
                raise HTTPException(
                    status_code=409,
                    detail="Idempotency key was already used for a different event",
                )
            response.status_code = 200
            return _event_response(existing, replayed=True)

        event = PocSyncEvent(
            idempotency_key=idempotency_key,
            event_type=body.event_type,
            payload=body.payload,
        )
        session.add(event)
        try:
            session.commit()
        except IntegrityError:
            # A concurrent request may have inserted the key after our read.
            session.rollback()
            raced = session.scalar(
                select(PocSyncEvent).where(PocSyncEvent.idempotency_key == idempotency_key)
            )
            if raced is None:
                raise HTTPException(status_code=409, detail="Event could not be committed")
            if raced.event_type != body.event_type or raced.payload != body.payload:
                raise HTTPException(
                    status_code=409,
                    detail="Idempotency key was already used for a different event",
                )
            response.status_code = 200
            return _event_response(raced, replayed=True)
        except SQLAlchemyError as exc:
            session.rollback()
            raise HTTPException(status_code=503, detail="Database write failed") from exc

        session.refresh(event)
        response.status_code = 201
        return _event_response(event, replayed=False)

    @app.get("/poc/events/{event_id}")
    def get_event(event_id: int, session: Session = Depends(get_session)) -> dict[str, Any]:
        event = session.get(PocSyncEvent, event_id)
        if event is None:
            raise HTTPException(status_code=404, detail="Event not found")
        return _event_response(event, replayed=False)

    return app
