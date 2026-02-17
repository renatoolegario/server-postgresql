#!/bin/bash

# 1. Caminhos e Configurações
BASE_DIR=$(pwd)
RESTORE_DIR="$BASE_DIR/restore"
ENV_FILE="$BASE_DIR/.env"
FILE_NAME=$1

# 2. Verifica se o nome do arquivo foi passado
if [ -z "$FILE_NAME" ]; then
    echo "ERRO: Você precisa passar o nome do arquivo. Exemplo: ./restore/download.sh backup.sql.gz"
    exit 1
fi

# 3. Carrega variáveis do .env para pegar o nome do Bucket
if [ -f "$ENV_FILE" ]; then
    export $(grep -E '^[A-Z0-9_]+=' "$ENV_FILE" | xargs)
fi

echo "--- Iniciando Download do R2 ---"
echo "Arquivo: $FILE_NAME"

# 4. Limpa a pasta restore antes do download (opcional, para manter apenas o atual)
rm -f $RESTORE_DIR/*.sql.gz

# 5. Executa o download usando o container do RClone
# Usamos o 'docker exec' para aproveitar a configuração que já funciona lá dentro
docker exec -it backup_manager rclone copy r2:"$R2_BUCKET_NAME/$FILE_NAME" /app/restore/

if [ $? -eq 0 ]; then
    echo "-------------------------------------------"
    echo "SUCESSO: Arquivo baixado para a pasta restore/"
    ls -lh "$RESTORE_DIR/$FILE_NAME"
    echo "-------------------------------------------"
else
    echo "ERRO: Falha ao baixar o arquivo do R2. Verifique se o nome está correto."
fi