## 🚀 FastAPI Demo

Учебный проект по разработке REST API на **FastAPI** с использованием **Docker**, **Docker Registry** и **Watchtower**.

Проект демонстрирует полный цикл контейнеризации приложения и автоматического развёртывания новой версии на удалённом сервере: REST API с CRUD, упаковка в Docker-образ и публикация в приватный Docker Registry. На сервере контейнер приложения автоматически обновляется через Watchtower.

                 Локальный проект
                        │
                 разработка FastAPI
                        │
                        ▼
                    make bp
                        │
                        ▼
              Docker Registry (HTTPS)
                        │
                        ▼
                  Watchtower (VPS)
                        │
                        ▼
           Автоматическое обновление
                        │
                        ▼
            FastAPI Container (Docker)
---

## Краткое описание

Проект демонстрирует полный цикл работы Junior Python Developer с контейнерами:

1. разработка API на FastAPI;
2. локальный запуск через uvicorn;
3. сборка Docker-образа;
4. публикация образа в Docker Registry;
5. автоматическое обновление запущенного контейнера на сервере через Watchtower.

Данные элементов хранятся **в памяти процесса** (словарь Python). После перезапуска контейнера данные сбрасываются — так сделано намеренно, без базы данных.

---

## Возможности проекта

- корневой эндпоинт `/`;
- проверка состояния `/health`;
- информация о приложении `/info`;
- CRUD для элементов: `GET/POST /items`, `GET/PUT/DELETE /items/{id}`;
- конфигурация через переменные окружения и файл `.env`;
- сборка и публикация образа командой `make bp`;
- автоматическое обновление контейнера на сервере (Watchtower + label).

Интерактивная документация API доступна по адресу `/docs` (Swagger UI).

---

## Структура проекта

```text
FastAPI/
├── main.py                 # приложение FastAPI и эндпоинты
├── config.py               # загрузка настроек из .env
├── requirements.txt        # зависимости Python
├── Dockerfile              # сборка Docker-образа
├── .dockerignore           # исключения из контекста сборки
├── Makefile                # автоматизация: build, login, push, run
├── env.example             # пример переменных окружения
├── .env                    # локальные секреты (не коммитить)
└── scripts/
    ├── docker_login.py     # безопасный docker login из .env
    ├── debug_make_env.py   # диагностика передачи пароля (без вывода секрета)
    └── regenerate-registry-cert.sh  # перевыпуск TLS-сертификата registry
```

> Docker Registry и Watchtower развёрнуты **отдельно** — в проекте Autodeploy на сервере (`/root/Autodeploy`). В этом репозитории их `docker-compose.yml` нет.

---

## Используемые технологии

| Технология | Назначение |
|------------|------------|
| **Python 3.11+ / 3.12** | язык приложения |
| **FastAPI** | веб-фреймворк и REST API |
| **Uvicorn** | ASGI-сервер |
| **Pydantic** | валидация запросов и ответов |
| **python-dotenv** | чтение переменных из `.env` |
| **Docker** | сборка и запуск контейнера приложения |
| **Docker Registry** | хранение образов на сервере (HTTPS, порт 5000) |
| **Makefile** | команды сборки, публикации и локального запуска |
| **Docker Compose** | на сервере: Registry + Watchtower (проект Autodeploy) |
| **Watchtower** | автоматическое обновление контейнеров при новом образе |

---

## Как запустить локально

### 1. Подготовка

```bash
cp env.example .env
pip install -r requirements.txt
```

Заполните `.env` (имя приложения, порт, параметры registry при необходимости).

### 2. Запуск без Docker

```bash
make run
```

Эквивалент:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Откройте:

- API: http://localhost:8000/
- Swagger: http://localhost:8000/docs
- Health: http://localhost:8000/health

### 3. Запуск в Docker (локально)

```bash
make run-docker
```

Команда соберёт образ и запустит контейнер с пробросом порта и `--env-file .env`.

---

## Сборка Docker-образа

Убедитесь, что **Docker Desktop** запущен (`docker version` показывает Client и Server).

```bash
make build
```

Будут созданы локальные теги:

- `fastapi-demo:<APP_VERSION>` (например `1.0.1`);
- `fastapi-demo:latest`.

Версия берётся из `.env` (`APP_VERSION`).

---

## Публикация в Docker Registry

В `.env` должны быть заданы:

```env
REGISTRY_HOST=194.67.103.128:5000
REGISTRY_USER=your_username
REGISTRY_PASSWORD=your_password
IMAGE_NAME=fastapi-demo
APP_VERSION=1.0.1
```

`REGISTRY_HOST` указывайте как `host:port` **без** `https://`. Docker подключается к registry по HTTPS.

Основная команда (сборка → теги → login → push):

```bash
make bp
```

По шагам:

```bash
make build
make tag
make login
make push
```

В registry появятся образы:

- `REGISTRY_HOST/fastapi-demo:APP_VERSION`
- `REGISTRY_HOST/fastapi-demo:latest`

Вход в registry выполняется скриптом `scripts/docker_login.py` (пароль передаётся через stdin, без проблем `echo` в `cmd.exe` на Windows).

---

## Автоматическое обновление через Watchtower

Watchtower и Docker Registry работают на сервере в проекте **Autodeploy** через Docker Compose.

### Режим Watchtower

Используется режим отбора контейнеров по **labels**:

```env
WATCHTOWER_LABEL_ENABLE=true
```

**Не используется** режим:

```env
WATCHTOWER_SCOPE=global
```

При `WATCHTOWER_SCOPE=global` Watchtower ищет контейнеры с scope-меткой `global`. Если у приложения такой метки нет, в логах будет `scanned=0`, и обновления не произойдут.

### Метка на контейнере приложения

Контейнер приложения должен быть запущен с label:

```text
com.centurylinklabs.watchtower.enable=true
```

Пример запуска на сервере после `make bp`:

```bash
docker run -d \
  --name fastapi-demo \
  --restart unless-stopped \
  -p 8000:8000 \
  --label com.centurylinklabs.watchtower.enable=true \
  194.67.103.128:5000/fastapi-demo:latest
```

### Как работает автообновление

1. Локально выполняется `make bp` — новый образ уходит в Registry с тегом `latest`.
2. Watchtower периодически опрашивает Registry (интервал задаётся `WATCHTOWER_POLL_INTERVAL`).
3. Если образ изменился, Watchtower пересоздаёт контейнер с label `enable=true`.
4. В логах ожидается `scanned=1` (контейнер найден) и при обновлении `updated=1`.

Проверка логов Watchtower на сервере:

```bash
docker logs watchtower
```

или:

```bash
docker logs watchtower --tail 30
```

---

## Проверка работы приложения

### Health

```bash
curl http://localhost:8000/health
```

Ожидаемый ответ:

```json
{"status":"ok"}
```

### Информация о приложении

```bash
curl http://localhost:8000/info
```

### CRUD (кратко)

```bash
# создать
curl -X POST http://localhost:8000/items \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"Notebook\",\"price\":9.99}"

# список
curl http://localhost:8000/items

# один элемент
curl http://localhost:8000/items/1
```

Документация с формами запросов: http://localhost:8000/docs

---

## Полезные команды

| Команда | Описание |
|---------|----------|
| `make help` | список целей Makefile |
| `make run` | локальный запуск uvicorn с `--reload` |
| `make build` | сборка Docker-образа |
| `make bp` | сборка, тегирование, login и push в Registry |
| `make login` | вход в Docker Registry |
| `make push` | отправка уже собранных тегов в Registry |
| `make run-docker` | сборка и запуск контейнера локально |
| `make clean` | удаление локальных образов проекта |
| `docker logs watchtower` | логи Watchtower на сервере |
| `curl http://localhost:8000/health` | проверка доступности API |

---

## Что было реализовано в проекте

1. **FastAPI-приложение** с эндпоинтами `/`, `/health`, `/info` и CRUD `/items`.
2. **Pydantic-модели** для создания и обновления элементов, ответы с валидацией.
3. **In-memory хранилище** элементов (без БД) для учебного сценария.
4. **Конфигурация через `.env`** (`config.py` + `python-dotenv`).
5. **Dockerfile** на базе `python:3.12-slim`, запуск через uvicorn.
6. **Makefile** с командами `build`, `tag`, `login`, `push`, `bp`, `run`, `run-docker`, `clean`, `help`.
7. **Публикация в приватный Docker Registry** с тегами версии и `latest`.
8. **Безопасный `docker login`** через Python-скрипт (совместимость с Windows + GNU Make).
9. **Интеграция с Watchtower** на сервере Autodeploy: режим `WATCHTOWER_LABEL_ENABLE=true` и label `com.centurylinklabs.watchtower.enable=true` на контейнере приложения.
10. **Пример переменных окружения** в `env.example`.

---

## Замечания

- Файл `.env` содержит секреты (пароль registry) — не добавляйте его в git.
- Для HTTPS-registry сертификат сервера должен содержать IP/DNS в SAN; клиент Docker должен доверять CA.
- На Windows перед `make bp` / `make build` должен быть запущен Docker Desktop.
