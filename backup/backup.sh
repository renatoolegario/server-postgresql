#!/bin/sh
set -eu

# ---- validações (falha rápido) ----
: "${POSTGRES_DB:?POSTGRES_DB não definido}"
: "${POSTGRES_USER:?POSTGRES_USER não definido}"
: "${PGHOST:?PGHOST não definido}"
: "${R2_BUCKET_NAME:?R2_BUCKET_NAME não definido}"

# se você usa POSTGRES_PASSWORD, exporta para o pg_dump funcionar sem prompt
if [ -z "${PGPASSWORD:-}" ] && [ -n "${POSTGRES_PASSWORD:-}" ]; then
  export PGPASSWORD="$POSTGRES_PASSWORD"
fi

# se ainda não tem senha, vai falhar no pg_dump dependendo do auth
# (se seu Postgres aceita trust na rede interna, pode funcionar sem)
# : "${PGPASSWORD:?PGPASSWORD/POSTGRES_PASSWORD não definido}"

# ---- paths e nome do arquivo ----
TIMESTAMP="$(date +"%Y-%m-%d_%H-%M-%S")"
FILENAME="backup_${POSTGRES_DB}_${TIMESTAMP}.sql.gz"
LOCAL_DIR="/app/backups"
LOCAL_PATH="${LOCAL_DIR}/${FILENAME}"

mkdir -p "$LOCAL_DIR"

echo "[$(date)] --- Iniciando Backup para Cloudflare R2 ---"
echo "[$(date)] Banco: $POSTGRES_DB | Host: $PGHOST | Usuário: $POSTGRES_USER"
echo "[$(date)] Arquivo local: $LOCAL_PATH"
echo "[$(date)] Bucket: $R2_BUCKET_NAME"

# ---- 1) dump + gzip ----
echo "[$(date)] Gerando dump..."
# OBS: --no-owner/--no-acl ajuda a restaurar em ambientes diferentes sem dor de cabeça
pg_dump -h "$PGHOST" -U "$POSTGRES_USER" --no-owner --no-acl "$POSTGRES_DB" | gzip -9 > "$LOCAL_PATH"
echo "[$(date)] Dump concluído com sucesso."

# ---- 2) upload R2 ----
echo "[$(date)] Enviando para Cloudflare R2..."
rclone copy "$LOCAL_PATH" "r2:${R2_BUCKET_NAME}/" \
  --s3-no-check-bucket \
  --s3-chunk-size 64M

echo "[$(date)] Sucesso! Arquivo salvo no Cloudflare R2."
rm -f "$LOCAL_PATH"

# ---- limpeza ----
find "$LOCAL_DIR" -type f -name '*.sql.gz' -mtime +7 -delete || true

echo "[$(date)] --- Fim do Processo ---"