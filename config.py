"""
Загрузка настроек приложения из .env и переменных окружения.

Порядок приоритета (от высшего к низшему):
1. Уже заданные переменные окружения ОС (export, docker -e)
2. Значения из файла .env в корне проекта
3. Значения по умолчанию в коде
"""

from __future__ import annotations

import os
from pathlib import Path

from dotenv import load_dotenv

# .env рядом с main.py — путь не зависит от текущей рабочей директории
BASE_DIR = Path(__file__).resolve().parent
load_dotenv(BASE_DIR / ".env")

APP_NAME = os.getenv("APP_NAME", "FastAPI Demo")
APP_VERSION = os.getenv("APP_VERSION", "1.0.0")
APP_ENV = os.getenv("APP_ENV", "development")
PORT = int(os.getenv("PORT", "8000"))
