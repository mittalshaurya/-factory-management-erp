"""Run the POC API against a disposable in-memory SQLite database."""

from sqlalchemy import create_engine
from sqlalchemy.pool import StaticPool
import uvicorn

from apps.api.poc.main import Base, create_app


engine = create_engine(
    "sqlite+pysqlite://",
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)
Base.metadata.create_all(engine)
app = create_app(engine)

if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=8765, log_level="warning")
