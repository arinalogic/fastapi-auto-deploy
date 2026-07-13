# Лёгкий базовый образ Python
FROM python:3.12-slim

# Рабочая директория внутри контейнера
WORKDIR /app

# Сначала зависимости — лучше кэшируется слой Docker
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Код приложения (все модули, которые импортирует main.py)
COPY main.py config.py ./

# Версию можно передать при сборке: docker build --build-arg APP_VERSION=1.0.0
ARG APP_VERSION=1.0.0

# Версия и окружение (можно переопределить при запуске контейнера)
ENV APP_NAME="FastAPI Demo" \
    APP_VERSION=${APP_VERSION} \
    APP_ENV="production" \
    PYTHONUNBUFFERED=1

EXPOSE 8000

# Uvicorn слушает все интерфейсы, чтобы порт был доступен с хоста
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
