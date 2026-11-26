from __future__ import annotations

import json
import logging
from typing import Any

import asyncpg

from app.core.scope import SCOPE_LABELS

logger = logging.getLogger(__name__)

_DETAIL_SELECT = """
SELECT
    d.id,
    d.name,
    d.description,
    d.ingredients,
    d.caution_message,
    d.source_refs,
    d.source_titles,
    d.image_ref,
    d.created_at,
    COALESCE(
        json_agg(
            json_build_object(
                'name', a.name,
                'presence', da.presence,
                'notes', da.notes
            ) ORDER BY a.name
        ) FILTER (WHERE a.id IS NOT NULL),
        '[]'::json
    ) AS allergens
FROM delicacies AS d
LEFT JOIN delicacy_allergens AS da ON da.delicacy_id = d.id
LEFT JOIN allergens AS a ON a.id = da.allergen_id
"""


class PostgresRepository:
    def __init__(self, database_url: str) -> None:
        self._database_url = database_url
        self._pool: asyncpg.Pool | None = None
        self.available = False

    async def connect(self) -> None:
        if not self._database_url:
            return
        try:
            url = self._database_url.replace("postgresql+asyncpg://", "postgresql://", 1)
            self._pool = await asyncpg.create_pool(url, min_size=1, max_size=5, timeout=5)
            async with self._pool.acquire() as connection:
                await connection.fetchval("SELECT 1")
            self.available = True
        except Exception as exc:  # Startup remains usable when local PostgreSQL is not provided.
            logger.warning("PostgreSQL is not ready (%s)", type(exc).__name__)
            self._pool = None
            self.available = False

    async def close(self) -> None:
        if self._pool is not None:
            await self._pool.close()
            self._pool = None
        self.available = False

    async def list_delicacies(self, search: str = "", limit: int = 50) -> list[dict[str, Any]]:
        if self._pool is None:
            raise RuntimeError("database_unavailable")
        query = (
            _DETAIL_SELECT
            + """
WHERE ($1 = '' OR LOWER(d.name) LIKE '%' || LOWER($1) || '%')
  AND d.name = ANY($3::text[])
GROUP BY d.id
ORDER BY LOWER(d.name)
LIMIT $2
"""
        )
        async with self._pool.acquire() as connection:
            rows = await connection.fetch(query, search.strip(), limit, list(SCOPE_LABELS))
        return [self._serialize(row) for row in rows]

    async def get_delicacy(self, delicacy_id: int) -> dict[str, Any] | None:
        if self._pool is None:
            raise RuntimeError("database_unavailable")
        query = (
            _DETAIL_SELECT
            + """
WHERE d.id = $1
  AND d.name = ANY($2::text[])
GROUP BY d.id
"""
        )
        async with self._pool.acquire() as connection:
            row = await connection.fetchrow(query, delicacy_id, list(SCOPE_LABELS))
        return self._serialize(row) if row is not None else None

    async def get_delicacy_by_name(self, name: str) -> dict[str, Any] | None:
        if self._pool is None:
            raise RuntimeError("database_unavailable")
        query = (
            _DETAIL_SELECT
            + """
WHERE LOWER(d.name) = LOWER($1)
  AND d.name = ANY($2::text[])
GROUP BY d.id
"""
        )
        async with self._pool.acquire() as connection:
            row = await connection.fetchrow(query, name.strip(), list(SCOPE_LABELS))
        return self._serialize(row) if row is not None else None

    def _serialize(self, row: asyncpg.Record) -> dict[str, Any]:
        allergens = row["allergens"]
        if isinstance(allergens, str):
            allergens = json.loads(allergens)
        created_at = row["created_at"]
        return {
            "id": row["id"],
            "name": row["name"],
            "description": row["description"],
            "ingredients": list(row["ingredients"] or []),
            "caution_message": row["caution_message"],
            "source_refs": list(row["source_refs"] or []),
            "source_titles": list(row["source_titles"] or []),
            "image_ref": row["image_ref"],
            "created_at": created_at.isoformat() if created_at else None,
            "allergens": allergens or [],
        }
