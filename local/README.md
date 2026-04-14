# Pylon — Local Docker PoC

A self-contained Terraria dedicated server in Docker with a clean start / stop / backup lifecycle. This is the local validation path before the Terraform + AWS work begins.

## What it proves

- The Terraria server can be provisioned from a pinned upstream release with a reproducible image build.
- The server shuts down cleanly on `docker stop` (SIGTERM → `exit` → world saved → process exits 0).
- World backups can be triggered on a running server without downtime.
- Configuration is driven entirely by environment variables — the same surface we'll expose from Terraform later.

## Requirements

- Docker 23+ with Compose v2 and BuildKit (default on modern installs).
- ~250 MB of disk for the image, plus world data (~10–50 MB per world).

## Quickstart

```sh
cp .env.example .env
make build
make up
make logs        # watch world generation + server boot
```

First boot auto-creates a world per `.env`. World data lives in `./data/worlds/`, backups in `./data/backups/`.

Connect from the Terraria client: Multiplayer → Join via IP → `127.0.0.1:7777`.

## Lifecycle commands

| Command        | Effect                                                                |
|----------------|-----------------------------------------------------------------------|
| `make up`      | Start the server in the background.                                   |
| `make logs`    | Follow the live server console.                                       |
| `make save`    | Trigger an in-game save without stopping.                             |
| `make backup`  | Save, then copy the `.wld` into `./data/backups/` with a UTC timestamp. |
| `make down`    | Graceful stop — sends SIGTERM, server saves and exits within 120s.    |
| `make restart` | `down` then `up`. World persists.                                     |
| `make clean`   | Stop and delete **all** world + backup data. Destructive.             |

## How the clean shutdown works

The container runs an entrypoint (`entrypoint.sh`) that:

1. Creates a FIFO at `/tmp/pylon.in` and keeps the write end open on fd 3 so the server's stdin never sees EOF.
2. Launches `TerrariaServer.bin.x86_64` in the background, reading from the FIFO.
3. Traps SIGTERM / SIGINT and writes `exit` into the FIFO, which Terraria interprets as "save world then exit cleanly."
4. Waits for the server process to finish before exiting itself.

External tools (`make save`, `make backup`) use the same FIFO via `docker exec`, so in-game commands can be injected at any time without attaching a TTY.

## Configuration

All knobs live in `.env` (copied from `.env.example`):

| Variable              | Purpose                                                   |
|-----------------------|-----------------------------------------------------------|
| `PYLON_WORLD_NAME`    | World file basename (becomes `<name>.wld`).               |
| `PYLON_WORLD_SIZE`    | `1` small, `2` medium, `3` large.                         |
| `PYLON_DIFFICULTY`    | `0` classic, `1` expert, `2` master, `3` journey.         |
| `PYLON_SEED`          | Optional world seed. Blank = random.                      |
| `PYLON_MAX_PLAYERS`   | Slot count.                                               |
| `PYLON_PORT`          | Host port (container is always 7777).                     |
| `PYLON_PASSWORD`      | Optional server password.                                 |
| `PYLON_MOTD`          | Message of the day.                                       |

Changing a world-generation knob (`SIZE`, `DIFFICULTY`, `SEED`) only takes effect if the world file doesn't already exist. To regenerate: `make clean` then `make up`.

## Image details

- Base: `debian:stable-slim` with `tini` as PID 1.
- Non-root user `pylon` (uid 1000).
- Terraria version is pinned via `TERRARIA_VERSION` build arg (default `1456` = 1.4.5.6). Bump and rebuild to upgrade.
- Upstream zip is downloaded from `terraria.org` at build time.

## Layout

```
local/
├── Dockerfile          Multi-stage build: fetch + runtime
├── docker-compose.yml  Single-service compose with bind-mount volume
├── entrypoint.sh       FIFO + SIGTERM trap
├── Makefile            Lifecycle commands
├── .env.example        Config template
└── data/               (gitignored) worlds/ and backups/
```
