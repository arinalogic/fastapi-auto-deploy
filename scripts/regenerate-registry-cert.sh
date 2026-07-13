# Скрипт для администратора сервера реестра (Linux).
# Перевыпускает TLS-сертификат с IP и/или DNS в SAN.
# После выполнения перезапустите контейнер registry.

set -euo pipefail

REGISTRY_IP="${REGISTRY_IP:-194.67.103.128}"
REGISTRY_DNS="${REGISTRY_DNS:-}"
CERT_DIR="${CERT_DIR:-./certs}"

mkdir -p "$CERT_DIR"

SAN="IP:${REGISTRY_IP}"
if [ -n "$REGISTRY_DNS" ]; then
  SAN="${SAN},DNS:${REGISTRY_DNS}"
fi

openssl req -newkey rsa:4096 -nodes -sha256 -days 365 \
  -keyout "${CERT_DIR}/domain.key" \
  -x509 -out "${CERT_DIR}/domain.crt" \
  -subj "/C=RU/O=Local Docker Registry/CN=${REGISTRY_IP}" \
  -addext "subjectAltName=${SAN}"

echo "Created:"
echo "  ${CERT_DIR}/domain.crt"
echo "  ${CERT_DIR}/domain.key"
echo "Mount them into registry container and restart it."
