"""
Тестовое FastAPI-приложение с in-memory CRUD для элементов.
Данные хранятся в словаре — без БД, чтобы быстро понять работу API.
"""

from __future__ import annotations

from typing import Optional

from fastapi import FastAPI, HTTPException, status
from fastapi.responses import Response
from pydantic import BaseModel, Field

from config import APP_ENV, APP_NAME, APP_VERSION, PORT

app = FastAPI(
    title=APP_NAME,
    version=APP_VERSION,
    description="Тестовое FastAPI-приложение с CRUD для элементов",
)


# --- Модели данных (Pydantic проверяет тело запроса/ответа) ---


class ItemCreate(BaseModel):
    """Тело запроса при создании элемента."""

    name: str = Field(..., min_length=1, max_length=100, examples=["Notebook"])
    description: Optional[str] = Field(
        default=None, max_length=500, examples=["A lined notebook"]
    )
    price: float = Field(..., gt=0, examples=[9.99])


class ItemUpdate(BaseModel):
    """Тело запроса при обновлении: все поля опциональны."""

    name: Optional[str] = Field(default=None, min_length=1, max_length=100)
    description: Optional[str] = Field(default=None, max_length=500)
    price: Optional[float] = Field(default=None, gt=0)


class Item(ItemCreate):
    """Элемент с идентификатором (ответ API)."""

    id: int


# In-memory «база»: id -> Item. Потеряется при перезапуске — так и задумано.
_items: dict[int, Item] = {}
_next_id: int = 1


def _get_next_id() -> int:
    """Выдаёт следующий свободный id и увеличивает счётчик."""
    global _next_id
    current = _next_id
    _next_id += 1
    return current


# --- Эндпоинты ---


@app.get("/")
def root() -> dict[str, str]:
    """Корневой эндпоинт — быстрая проверка, что сервис отвечает."""
    return {
        "message": f"Welcome to {APP_NAME}",
        "docs": "/docs",
        "health": "/health",
    }


@app.get("/health")
def health() -> dict[str, str]:
    """Проверка состояния (удобно для Docker/K8s liveness/readiness)."""
    return {"status": "ok",
            "version": "2.0.1"}


@app.get("/info")
def info() -> dict[str, str | int]:
    """Информация о приложении и количестве элементов в памяти."""
    return {
        "name": APP_NAME,
        "version": APP_VERSION,
        "environment": APP_ENV,
        "port": PORT,
        "items_count": len(_items),
    }


@app.get("/items", response_model=list[Item])
def list_items() -> list[Item]:
    """Список всех элементов."""
    return list(_items.values())


@app.get("/items/{item_id}", response_model=Item)
def get_item(item_id: int) -> Item:
    """Получить один элемент по id."""
    item = _items.get(item_id)
    if item is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Item with id={item_id} not found",
        )
    return item


@app.post("/items", response_model=Item, status_code=status.HTTP_201_CREATED)
def create_item(payload: ItemCreate) -> Item:
    """Создать элемент. Сервер сам назначает id."""
    item = Item(id=_get_next_id(), **payload.model_dump())
    _items[item.id] = item
    return item


@app.put("/items/{item_id}", response_model=Item)
def update_item(item_id: int, payload: ItemUpdate) -> Item:
    """Обновить элемент. Переданные поля заменяют старые значения."""
    existing = _items.get(item_id)
    if existing is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Item with id={item_id} not found",
        )

    # exclude_unset=True — меняем только то, что пришло в JSON
    updates = payload.model_dump(exclude_unset=True)
    updated = existing.model_copy(update=updates)
    _items[item_id] = updated
    return updated


@app.delete(
    "/items/{item_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response,
)
def delete_item(item_id: int) -> Response:
    """Удалить элемент. 204 без тела ответа — типичный REST-стиль."""
    if item_id not in _items:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Item with id={item_id} not found",
        )
    del _items[item_id]
    return Response(status_code=status.HTTP_204_NO_CONTENT)
