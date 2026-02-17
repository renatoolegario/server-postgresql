# Docker Postgres Backup & Restore (Cloudflare R2)

Este projeto automatiza o backup e a restauração de bancos de dados PostgreSQL utilizando Docker e Cloudflare R2 como armazenamento de objetos.

## 🚀 Como Buildar do Zero

1. **Clone o repositório**:
   ```bash
   git clone https://github.com/renatoolegario/server-postgresql.git
   cd server-postgresql
   ```

2. **Configure o ambiente**:
   Copie o arquivo de exemplo e preencha com suas credenciais do Cloudflare R2.
   ```bash
   cp .env.example .env
   ```

3. **Suba os containers**:
   Este comando constrói as imagens e inicia o banco de dados e o worker de backup.
   ```bash
   docker-compose up -d --build
   ```

## 💾 Comandos de Backup

O backup ocorre automaticamente via Cron (conforme configurado no .env), mas você pode disparar manualmente:

**Realizar backup agora e enviar ao R2:**
```bash
set -a
source .env
set +a
docker exec -it "$SERVER_NAME"_backup_manager /app/backup.sh
```

## 📥 Comando para Download de Backup

Para baixar um arquivo específico que está armazenado no Cloudflare R2 para a sua pasta local `restore/`:

1. **Dê permissão ao script**:
   ```bash
   chmod +x restore/download.sh
   ```

2. **Execute o download**:
   Substitua pelo nome exato do arquivo no R2.
   ```bash
   ./restore/download.sh backup_X_2026-02-16_22-00-00.sql.gz
   ```

## 🛠️ Comandos para Restaurar

O script de restauração identifica automaticamente o arquivo `.sql.gz` presente na pasta `restore/`, limpa o banco de dados atual e injeta os dados do backup.

1. **Dê permissão ao script**:
   ```bash
   chmod +x restore/restore.sh
   ```

2. **Execute a restauração**:
   ```bash
   ./restore/restore.sh
   ```
   > **Nota**: O script solicitará uma confirmação (s/n) antes de apagar os dados atuais.

## 🔍 Comandos Úteis

**Listar todos os backups disponíveis no Cloudflare R2:**
```bash
set -a
source .env
set +a
docker exec -it "$SERVER_NAME"_backup_manager sh -c 'rclone lsf r2:"$R2_BUCKET_NAME"'
```

**Verificar logs do container de backup:**
```bash
set -a
source .env
set +a
docker logs -f "$SERVER_NAME"_backup_manager
```