#!/bin/bash

# 1. Caminhos Absolutos
BASE_DIR=$(pwd)
RESTORE_DIR="$BASE_DIR/restore"
ENV_FILE="$BASE_DIR/.env"

# 2. Localiza o primeiro arquivo .sql.gz
BACKUP_FILE=$(ls $RESTORE_DIR/*.sql.gz 2>/dev/null | head -n 1)

# 3. Carrega variáveis do .env de forma segura
if [ -f "$ENV_FILE" ]; then
    # O grep garante que só pegamos linhas que REALMENTE são variáveis (CHAVE=VALOR)
    # e que não começam com espaços ou comentários.
    export $(grep -E '^[A-Z0-9_]+=' "$ENV_FILE" | xargs)
fi

# 4. Verificação de arquivo
if [ -z "$BACKUP_FILE" ]; then
    echo "ERRO: Nenhum arquivo .sql.gz encontrado em $RESTORE_DIR"
    exit 1
fi

echo "--- Iniciando Restauração Automática ---"
echo "Arquivo: $(basename $BACKUP_FILE)"
echo "Banco Destino: $POSTGRES_DB"

# 5. Confirmação
read -p "Deseja apagar o banco atual e restaurar? (s/n): " confirm
if [[ $confirm != "s" ]]; then
    echo "Operação cancelada."
    exit 1
fi

echo "Limpando conexões e recriando banco..."
docker exec -i postgres_db psql -U $POSTGRES_USER -d postgres -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '$POSTGRES_DB' AND pid <> pg_backend_pid();" > /dev/null
docker exec -i postgres_db dropdb --if-exists -U $POSTGRES_USER $POSTGRES_DB
docker exec -i postgres_db createdb -U $POSTGRES_USER $POSTGRES_DB

echo "Restaurando dados... (Isso pode demorar dependendo do tamanho)"
# O "2>/dev/null" no final ignora erros de parâmetros desconhecidos como 'transaction_timeout'
zcat "$BACKUP_FILE" | docker exec -i postgres_db psql -U $POSTGRES_USER -d $POSTGRES_DB 2>restore_errors.log

if [ $? -eq 0 ]; then
    echo "-------------------------------------------"
    echo "SUCESSO: O banco foi restaurado!"
    echo "Dica: Erros menores foram salvos em restore_errors.log"
    echo "-------------------------------------------"
else
    echo "ERRO: Falha crítica na restauração."
fi