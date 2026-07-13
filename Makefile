# =============================================================================
# Настройки читаются из .env (см. env.example)
# REGISTRY_HOST: host:port, Docker подключается по HTTPS (схему не указывать)
# Переопределение: make bp REGISTRY_HOST=... APP_VERSION=...
# =============================================================================
ENV_FILE := .env

# Чтение одной переменной из .env через python-dotenv (без лишнего \n от print)
read_env = $(shell python -c "import sys; from dotenv import dotenv_values; c=dotenv_values('$(ENV_FILE)'); sys.stdout.write(c.get('$(1)','$(2)') or '$(2)')")

REGISTRY_HOST ?= $(call read_env,REGISTRY_HOST,registry.example.com)
REGISTRY_USER ?= $(call read_env,REGISTRY_USER,your_username)
REGISTRY_PASSWORD ?= $(call read_env,REGISTRY_PASSWORD,your_password)
IMAGE_NAME ?= $(call read_env,IMAGE_NAME,fastapi-demo)
APP_VERSION ?= $(call read_env,APP_VERSION,1.0.0)
PORT ?= $(call read_env,PORT,8000)

# Полные теги: версия + latest
IMAGE_TAG_VERSION := $(REGISTRY_HOST)/$(IMAGE_NAME):$(APP_VERSION)
IMAGE_TAG_LATEST  := $(REGISTRY_HOST)/$(IMAGE_NAME):latest

.PHONY: bp login build tag push run run-docker clean help

# -----------------------------------------------------------------------------
# Вход в Docker-реестр
# -----------------------------------------------------------------------------
login:
	@echo "Logging in to $(REGISTRY_HOST)..."
	@python scripts/docker_login.py

# -----------------------------------------------------------------------------
# Сборка Docker-образа
# -----------------------------------------------------------------------------
build:
	@echo "Building image $(IMAGE_NAME):$(APP_VERSION)..."
	docker build \
		--build-arg APP_VERSION=$(APP_VERSION) \
		-t $(IMAGE_NAME):$(APP_VERSION) \
		-t $(IMAGE_NAME):latest \
		.

# -----------------------------------------------------------------------------
# Тегирование образа для удалённого реестра
# -----------------------------------------------------------------------------
tag:
	@echo "Tagging $(IMAGE_TAG_VERSION) and $(IMAGE_TAG_LATEST)..."
	docker tag $(IMAGE_NAME):$(APP_VERSION) $(IMAGE_TAG_VERSION)
	docker tag $(IMAGE_NAME):latest $(IMAGE_TAG_LATEST)

# -----------------------------------------------------------------------------
# Отправка образа в реестр
# -----------------------------------------------------------------------------
push:
	@echo "Pushing $(IMAGE_TAG_VERSION) and $(IMAGE_TAG_LATEST)..."
	docker push $(IMAGE_TAG_VERSION)
	docker push $(IMAGE_TAG_LATEST)

# -----------------------------------------------------------------------------
# Основная команда: сборка + теги + вход + отправка (версия + latest)
# -----------------------------------------------------------------------------
bp: build tag login push
	@echo "Done: published $(IMAGE_TAG_VERSION) and $(IMAGE_TAG_LATEST)"

# -----------------------------------------------------------------------------
# Локальный запуск через uvicorn (без Docker)
# -----------------------------------------------------------------------------
run:
	uvicorn main:app --host 0.0.0.0 --port $(PORT) --reload

# -----------------------------------------------------------------------------
# Запуск в Docker
# -----------------------------------------------------------------------------
run-docker: build
	docker run --rm -p $(PORT):8000 --env-file $(ENV_FILE) $(IMAGE_NAME):$(APP_VERSION)

# -----------------------------------------------------------------------------
# Очистка локальных образов проекта
# -----------------------------------------------------------------------------
clean:
	-docker rmi $(IMAGE_TAG_VERSION) $(IMAGE_TAG_LATEST) 2>/dev/null || true
	-docker rmi $(IMAGE_NAME):$(APP_VERSION) $(IMAGE_NAME):latest 2>/dev/null || true
	@echo "Cleanup finished"

# -----------------------------------------------------------------------------
# Справка
# -----------------------------------------------------------------------------
help:
	@echo "Available targets:"
	@echo "  make bp          - build, tag, login and push (version + latest)"
	@echo "  make login       - docker login to registry"
	@echo "  make build       - build Docker image"
	@echo "  make tag         - tag image for remote registry"
	@echo "  make push        - push image to registry"
	@echo "  make run         - run locally with uvicorn"
	@echo "  make run-docker  - build and run in Docker"
	@echo "  make clean       - remove local project images"
	@echo "  make help        - show this help"
	@echo ""
	@echo "Registry settings:"
	@echo "  REGISTRY_HOST=$(REGISTRY_HOST)"
	@echo "  REGISTRY_USER=$(REGISTRY_USER)"
	@echo "  IMAGE_NAME=$(IMAGE_NAME)"
	@echo "  APP_VERSION=$(APP_VERSION)"
