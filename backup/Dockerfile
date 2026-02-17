FROM alpine:latest

# Instalação de dependências: client do postgres, rclone para nuvem e tzdata para o horário correto
RUN apk add --no-cache \
    postgresql-client \
    rclone \
    ca-certificates \
    tzdata

# Configura o fuso horário para Brasil/SP
ENV TZ=America/Sao_Paulo

WORKDIR /app

# Copia e dá permissão ao script
COPY backup.sh .
RUN chmod +x backup.sh

# Garante que a pasta de logs/backups temporários exista
RUN mkdir -p /app/backups

# Comando para criar o cron job dinamicamente e rodar o daemon do cron
CMD ["sh", "-c", "echo \"$BACKUP_CRON_SCHEDULE /app/backup.sh > /proc/1/fd/1 2>&1\" > /etc/crontabs/root && crond -f"]