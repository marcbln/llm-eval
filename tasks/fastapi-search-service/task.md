---
name: "FastAPI Search Service"
type: backend
estimated_time: 90min
---

# Build Python Hybrid Search Service (Headless Admin)

## 1. Problem Statement
Shopware needs a centrally managed search intelligence service capable of ingesting catalog data, storing semantic vectors, applying business rules, and serving both storefront and admin experiences through well-defined APIs. The current gap is the absence of an end-to-end implementation plan that captures scaffolding, search logic, rules management, documentation, and reporting requirements.

## 2. Project Environment
```
- Project Name: Python Project
- Frontend root: frontend
- Backend root: src
```
- Implementation ownership: AI coding agent (this plan is written for autonomous execution).
- External systems: Qdrant (vector DB), SQLite (business rules), Shopware data push.

## 3. Guiding Principles & Constraints
1. Follow SOLID principles—keep FastAPI routers thin, encapsulate business rules, and inject dependencies through constructors/factories.
2. Favor test-first development (pytest + httpx TestClient) and keep APIs aligned with `251231_2200__CHECKLIST__api_endpoints.md`.
3. All configuration via environment variables/.env; avoid hardcoding secrets.
4. Observability and documentation are mandatory deliverables, not optional polish.

## 4. Multi-Phase Implementation Plan

### Phase 1 – Foundation & Contracts (Immediate)
**Goal:** Establish project skeleton, dependency management, and mocked API contracts.
1. Initialize a `uv` project, create directories `src/api`, `src/core`, `src/domain`, `src/services`, `tests`, `var/data`.
2. Define core dependencies (`fastapi`, `uvicorn`, `pydantic`, `sqlmodel`, `pytest`, `httpx`, `qdrant-client`, `python-dotenv`, `sentence-transformers` placeholder).
3. Create base FastAPI app with routers for consumer search and admin ingestion endpoints returning stubbed payloads.
4. Write contract tests to validate payload schemas and HTTP codes.
5. Configure CI task (if applicable) to run `uv run pytest`.

```python
# src/api/main.py
from fastapi import FastAPI
from .routes import consumer, admin

def create_app() -> FastAPI:
    app = FastAPI(title="Hybrid Search Service")
    app.include_router(consumer.router, prefix="/search", tags=["consumer"])
    app.include_router(admin.router, prefix="/admin", tags=["admin"])
    return app
```

```toml
# pyproject.toml
[project]
name = "python-search-service"
requires-python = ">=3.12"
dependencies = [
    "fastapi",
    "uvicorn[standard]",
    "pydantic>=2.6",
    "sqlmodel",
    "qdrant-client",
    "python-dotenv",
    "sentence-transformers",
    "pytest",
    "httpx",
]
```

### Phase 2 – Domain Models & Validation Layer
**Goal:** Model all DTOs/entities and ensure validation + OpenAPI accuracy.
1. Add Pydantic models for search requests/responses, ingestion payloads, synonyms, redirects, boosting rules.
2. Centralize shared enums/constants under `src/domain`.
3. Refine routers to use models and raise validation errors when payloads violate contracts.
4. Extend tests with positive/negative fixtures.

```python
# src/domain/models.py
from pydantic import BaseModel, Field
from typing import Literal, List, Dict

class SearchQueryRequest(BaseModel):
    term: str = Field(min_length=1, max_length=256)
    limit: int = Field(default=20, ge=1, le=100)
    filters: Dict[str, list[str]] = {}

class SearchHit(BaseModel):
    id: str
    score: float
    payload: Dict[str, str | float | list[str]]

class SearchQueryResponse(BaseModel):
    type: Literal["hits", "redirect"]
    hits: List[SearchHit] | None = None
    redirect_url: str | None = None
```

### Phase 3 – Vector Search Engine Integration
**Goal:** Wire Qdrant, embeddings, and ingestion/search services.
1. Implement `core/config.py` for typed settings, delivering dependencies via factories.
2. Introduce `core/vector_client.py` to manage Qdrant client per SOLID single-responsibility.
3. Build `services/indexer.py` to generate embeddings and upsert into Qdrant collection `shopware_search_index`.
4. Build `services/search_engine.py` to handle query preprocessing, vector search, and response mapping.
5. Cover services with unit tests using fakes/mocks for Qdrant.

```python
# src/core/config.py
from pydantic_settings import BaseSettings

class Settings(BaseSettings):
    qdrant_host: str = "localhost"
    qdrant_port: int = 6333
    embedding_model: str = "sentence-transformers/all-MiniLM-L6-v2"

settings = Settings()
```

### Phase 4 – Business Rules & Persistence Layer
**Goal:** Persist synonyms/redirects/boost rules in SQLite via SQLModel and integrate into pipeline.
1. Create SQLModel tables + repositories for `Synonym`, `RedirectRule`, `BoostRule`.
2. Implement CRUD routers (`/admin/config/*`) with dependency-injected repositories.
3. Update search pipeline to expand queries using synonyms, short-circuit redirects, and adjust scoring via boosts.
4. Seed initial data with idempotent migrations or bootstrap script.
5. Extend test suite with DB-backed fixtures (temporary SQLite DB).

```python
# src/domain/entities.py
from sqlmodel import SQLModel, Field

class Synonym(SQLModel, table=True):
    id: int | None = Field(default=None, primary_key=True)
    source: str
    target: str
```

### Phase 5 – Observability, Documentation & Release Readiness
**Goal:** Harden service, expose health endpoints, and update user documentation.
1. Add `/health` and `/admin/stats` endpoints (uptime, Qdrant status, rule counts).
2. Add structured logging and correlation IDs for traceability.
3. Document deployment, environment variables, and API usage in `README.md`.
4. Provide usage examples/CLI snippets for ingestion + search.
5. Ensure tests and type checking pass.

```python
# src/api/routes/monitoring.py
@router.get("/health")
async def health():
    return {"status": "ok"}
```

### Phase 6 – QA & Final Validation
**Goal:** Validate end-to-end behavior and ensure all checks pass.
1. Run full automated test suite.
2. Verify OpenAPI schema is complete.
3. Ensure all linting and type checking passes.
