SHELL := /usr/bin/env bash
COMPOSE := docker compose
SERVICE := terraria
CONTAINER := pylon-terraria

.PHONY: help build up start down stop restart logs save backup status shell clean

help:
	@echo "Pylon — local Docker PoC"
	@echo ""
	@echo "  make build     Build the Terraria server image"
	@echo "  make up        Start server in background"
	@echo "  make down      Graceful stop + remove containers"
	@echo "  make restart   Graceful stop then start"
	@echo "  make logs      Tail server console"
	@echo "  make save      Trigger an in-game world save"
	@echo "  make backup    Save, then copy .wld into ./data/backups/ with timestamp"
	@echo "  make status    Show container status"
	@echo "  make shell     Open a shell inside the container"
	@echo "  make clean     Stop and delete ALL world + backup data (destructive)"

.env:
	@test -f .env || (echo "missing .env — run: cp .env.example .env" && exit 1)

data:
	@mkdir -p ./data/worlds ./data/backups

build: .env
	$(COMPOSE) build

up start: .env data
	$(COMPOSE) up -d
	@echo "server starting — follow with: make logs"

down stop:
	$(COMPOSE) stop -t 120
	$(COMPOSE) rm -f

restart: stop up

logs:
	$(COMPOSE) logs -f --tail=200 $(SERVICE)

save:
	@docker exec $(CONTAINER) sh -c 'echo save > /tmp/pylon.in'
	@echo "[pylon] save command sent"

backup: save
	@sleep 3
	@docker exec $(CONTAINER) sh -c 'set -e; \
		src=$$(ls /data/worlds/*.wld 2>/dev/null | head -n1); \
		if [ -z "$$src" ]; then echo "[pylon] no world file yet"; exit 1; fi; \
		base=$$(basename $$src .wld); \
		ts=$$(date -u +%Y%m%dT%H%M%SZ); \
		dest=/data/backups/$${base}-$${ts}.wld; \
		cp -p $$src $$dest; \
		echo "[pylon] backed up to $$dest ($$(du -h $$dest | cut -f1))"'

status:
	$(COMPOSE) ps

shell:
	$(COMPOSE) exec $(SERVICE) bash 2>/dev/null || $(COMPOSE) exec $(SERVICE) sh

clean:
	$(COMPOSE) down -v --remove-orphans
	rm -rf ./data
