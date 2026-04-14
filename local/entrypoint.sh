#!/bin/bash
set -euo pipefail

PYLON_DATA=/data
WORLD_DIR="${PYLON_DATA}/worlds"
BACKUP_DIR="${PYLON_DATA}/backups"
FIFO="/tmp/pylon.in"
CONFIG_FILE="/tmp/serverconfig.txt"

WORLD_NAME="${PYLON_WORLD_NAME:-pylon}"
WORLD_PATH="${WORLD_DIR}/${WORLD_NAME}.wld"

log() { echo "[pylon] $*"; }

mkdir -p "$WORLD_DIR" "$BACKUP_DIR"

# serverconfig.txt is rebuilt from env on every start so env is the source of truth.
{
  echo "world=${WORLD_PATH}"
  echo "worldname=${WORLD_NAME}"
  echo "autocreate=${PYLON_WORLD_SIZE:-2}"
  echo "difficulty=${PYLON_DIFFICULTY:-1}"
  echo "maxplayers=${PYLON_MAX_PLAYERS:-8}"
  echo "port=${PYLON_PORT:-7777}"
  echo "password=${PYLON_PASSWORD:-}"
  echo "motd=${PYLON_MOTD:-Welcome to Pylon}"
  [ -n "${PYLON_SEED:-}" ] && echo "seed=${PYLON_SEED}"
  echo "upnp=0"
} > "$CONFIG_FILE"

log "world=${WORLD_NAME} path=${WORLD_PATH}"

# FIFO for out-of-band command injection (save, backup, exit).
# fd 3 is held open read+write so the server's stdin never sees EOF when
# external writers come and go (e.g. `docker exec ... echo save > fifo`).
# rw-open avoids blocking on a missing reader at startup.
rm -f "$FIFO"
mkfifo "$FIFO"
exec 3<> "$FIFO"

SERVER_PID=0
cleanup() {
  if [ "$SERVER_PID" -ne 0 ] && kill -0 "$SERVER_PID" 2>/dev/null; then
    log "shutdown signal received — sending 'exit' to server"
    echo "exit" >&3 || true
  fi
}
trap cleanup SIGTERM SIGINT

cd /opt/terraria
export MONO_IOMAP=all

log "starting TerrariaServer"
./TerrariaServer.bin.x86_64 -config "$CONFIG_FILE" < "$FIFO" &
SERVER_PID=$!

# wait returns early on signal; loop until the server process is gone.
while kill -0 "$SERVER_PID" 2>/dev/null; do
  wait "$SERVER_PID" 2>/dev/null || true
done

exec 3>&-
log "server exited"
