#!/bin/sh

# Configurações de data e nome do arquivo
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
FILENAME="backup_${POSTGRES_DB}_${TIMESTAMP}.sql.gz"
LOCAL_PATH="/app/backups/$FILENAME"

echo "[$(date)] --- Iniciando Backup para Cloudflare R2 ---"

# 1. Realiza o Dump do Banco de Dados
echo "[$(date)] Gerando dump do banco: $POSTGRES_DB..."
pg_dump -h "$PGHOST" -U "$POSTGRES_USER" "$POSTGRES_DB" | gzip > "$LOCAL_PATH"

if [ $? -eq 0 ]; then
    echo "[$(date)] Dump concluído com sucesso."
    
    # 2. Upload via RClone para o Cloudflare R2 (Flags limpas)
    echo "[$(date)] Enviando para o Cloudflare R2 (Bucket: $R2_BUCKET_NAME)..."
    rclone copy "$LOCAL_PATH" r2:"$R2_BUCKET_NAME" \
        --s3-no-check-bucket \
        --s3-chunk-size 64M

    if [ $? -eq 0 ]; then
        echo "[$(date)] Sucesso! Arquivo salvo no Cloudflare R2."
        rm "$LOCAL_PATH"
    else
        echo "[$(date)] ERRO: Falha no upload para o R2."
    fi
else
    echo "[$(date)] ERRO: Falha ao gerar o dump do PostgreSQL."
fi

# Limpeza local de arquivos com mais de 7 dias
find /app/backups -type f -mtime +7 -delete

echo "[$(date)] --- Fim do Processo ---"