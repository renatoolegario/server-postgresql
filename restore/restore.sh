#!/bin/bash
set -euo pipefail

# 1. Caminhos Absolutos (raiz do projeto)
BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
RESTORE_DIR="$BASE_DIR/restore"
ENV_FILE="$BASE_DIR/.env"

# 2. Carrega variáveis do .env (forma segura)
if [ -f "$ENV_FILE" ]; then
  set -a
  # shellcheck disable=SC1090
  . "$ENV_FILE"
  set +a
else
  echo "ERRO: Arquivo .env não encontrado em: $ENV_FILE"
  exit 1
fi

# 3. Valida variáveis necessárias
: "${SERVER_NAME:?SERVER_NAME não definido no .env}"
: "${POSTGRES_DB:?POSTGRES_DB não definido no .env}"
: "${POSTGRES_USER:?POSTGRES_USER não definido no .env}"

POSTGRES_CONTAINER="${SERVER_NAME}_postgres"

# 4. Localiza o primeiro arquivo .sql.gz
BACKUP_FILE="$(ls -1 "$RESTORE_DIR"/*.sql.gz 2>/dev/null | head -n 1 || true)"

# 5. Verificação de arquivo
if [ -z "$BACKUP_FILE" ]; then
  echo "ERRO: Nenhum arquivo .sql.gz encontrado em $RESTORE_DIR"
  exit 1
fi

echo "--- Iniciando Restauração Automática ---"
echo "Arquivo: $(basename "$BACKUP_FILE")"
echo "Banco destino: $POSTGRES_DB"
echo "Container Postgres: $POSTGRES_CONTAINER"

# 6. Confirmação
read -r -p "Deseja apagar o banco atual e restaurar? (s/n): " confirm
if [ "$confirm" != "s" ]; then
  echo "Operação cancelada."
  exit 1
fi

# 7. Verifica se o container existe/está rodando
if ! docker ps --format '{{.Names}}' | grep -qx "$POSTGRES_CONTAINER"; then
  echo "ERRO: Container do Postgres não está rodando ou não existe: $POSTGRES_CONTAINER"
  echo "Containers Postgres encontrados:"
  docker ps --format '{{.Names}}' | grep -i postgres || true
  exit 1
fi

echo "Limpando conexões e recriando banco..."

# Finaliza conexões ativas
docker exec -i "$POSTGRES_CONTAINER" psql -U "$POSTGRES_USER" -d postgres -c \
  "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '$POSTGRES_DB' AND pid <> pg_backend_pid();" >/dev/null

# Drop & create
docker exec -i "$POSTGRES_CONTAINER" dropdb --if-exists -U "$POSTGRES_USER" "$POSTGRES_DB"
docker exec -i "$POSTGRES_CONTAINER" createdb -U "$POSTGRES_USER" "$POSTGRES_DB"

echo "Restaurando dados... (pode demorar dependendo do tamanho)"

# Restaura: descompacta e injeta
# Salva stderr do psql no arquivo de log local
zcat "$BACKUP_FILE" | docker exec -i "$POSTGRES_CONTAINER" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" 2> "$BASE_DIR/restore_errors.log"

echo "-------------------------------------------"
echo "SUCESSO: O banco foi restaurado!"
echo "Logs (se houver avisos): $BASE_DIR/restore_errors.log"
echo "-------------------------------------------"