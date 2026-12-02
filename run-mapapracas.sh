#!/bin/bash
# Wrapper do robô de atualização do MAPA DE PRAÇAS (opção 601 → ssw0752) — cron/escutador.
export TZ=America/Sao_Paulo

# pasta deste script (portável: funciona em qualquer caminho do servidor)
BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$BASE_DIR" || exit 1

# carrega o Node 20 via nvm, se existir (cron não carrega sozinho)
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh" && nvm use 20 >/dev/null 2>&1

# carrega variáveis do .env
if [ -f .env ]; then
  export $(grep -v '^#' .env | xargs)
fi

LOG_DIR="$BASE_DIR/logs"
mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/cron_mapapracas_$(date +%F).log"

LOCK_FILE="/tmp/robo-mapapracas0752.lock"

# O SSW recusa navegador headless (403 Forbidden): sem tela (servidor, sem DISPLAY) o node roda
# dentro de um Xvfb — igual ao run-pendentes.sh / run-baixa.sh. (02/12/2026)
NODE_BIN="$(command -v node || echo /usr/bin/node)"
if [ -z "$DISPLAY" ] && command -v xvfb-run >/dev/null 2>&1; then
  RODAR=(xvfb-run -a -s "-screen 0 1366x768x24" "$NODE_BIN")
else
  RODAR=("$NODE_BIN")
fi

{
  echo "[$(date)] 🔐 Tentando adquirir lock..."
  flock -n 200 || { echo "[$(date)] ⛔ Já há uma execução em andamento. Abortando."; exit 0; }
  echo "[$(date)] ✅ Lock adquirido. Iniciando robô do mapa de praças..."
  "${RODAR[@]}" mapapracas0752.js
  echo "[$(date)] ✅ Robô finalizado."
} 200>"$LOCK_FILE" >> "$LOG" 2>&1
