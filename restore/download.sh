#!/bin/bash
set -euo pipefail

# 1. Caminhos e Configurações
BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
RESTORE_DIR="$BASE_DIR/restore"
ENV_FILE="$BASE_DIR/.env"
FILE_NAME="${1:-}"

# 2. Verifica se o nome do arquivo foi passado
if [ -z "$FILE_NAME" ]; then
  echo "ERRO: Você precisa passar o nome do arquivo. Exemplo: ./restore/download.sh backup.sql.gz"
  exit 1
fi

# 3. Carrega variáveis do .env (do jeito correto)
if [ -f "$ENV_FILE" ]; then
  set -a
  # shellcheck disable=SC1090
  . "$ENV_FILE"
  set +a
else
  echo "ERRO: Arquivo .env não encontrado em: $ENV_FILE"
  exit 1
fi

# 3.1 Valida variáveis necessárias
: "${R2_BUCKET_NAME:?ERRO: R2_BUCKET_NAME não definido no .env}"
: "${SERVER_NAME:?ERRO: SERVER_NAME não definido no .env}"

CONTAINER="${SERVER_NAME}_backup_manager"

echo "--- Iniciando Download do R2 ---"
echo "Arquivo: $FILE_NAME"
echo "Bucket: $R2_BUCKET_NAME"
echo "Container: $CONTAINER"

# 4. Garante diretório restore
mkdir -p "$RESTORE_DIR"

# 4.1 Limpa a pasta restore antes do download (opcional)
rm -f "$RESTORE_DIR"/*.sql.gz || true

# 5. Verifica se o container existe/está rodando
if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER"; then
  echo "ERRO: Container não está rodando ou não existe: $CONTAINER"
  echo "Containers backup encontrados:"
  docker ps --format '{{.Names}}' | grep -i backup || true
  exit 1
fi

# 6. Download para dentro do container (pasta montada em volume para o host)
docker exec -it "$CONTAINER" sh -lc \
  "rclone copy r2:\"$R2_BUCKET_NAME/$FILE_NAME\" /app/restore/"

echo "-------------------------------------------"
echo "SUCESSO: Arquivo baixado para a pasta restore/"
ls -lh "$RESTORE_DIR/$FILE_NAME"
echo "-------------------------------------------"