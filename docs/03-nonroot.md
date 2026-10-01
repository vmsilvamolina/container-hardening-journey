# Paso 3: usuario no-root y runtime restringido

## Cambios en la imagen

- **`USER node`**: las imágenes oficiales de Node ya traen el usuario `node` (uid 1000), así que no hace falta crearlo.
- **El código queda en manos de root**: los archivos se copian sin `--chown`. El usuario `node` los puede leer pero no modificar, y si alguien compromete la app no puede reescribir `src/` ni `node_modules/`.
- **`HEALTHCHECK` sin curl**: `src/healthcheck.js` usa el módulo `http` de Node, así no hace falta instalar herramientas extra. Esto va a ser clave en el paso 5, donde la imagen no tiene shell.

## Cambios en el runtime (`compose.yaml`)

| Opción | Efecto |
|---|---|
| `read_only: true` | El filesystem raíz es de solo lectura |
| `tmpfs: /tmp` | Único lugar escribible, y vive en memoria |
| `cap_drop: [ALL]` | Sin capabilities de Linux. La app escucha en el 3000, así que no necesita `NET_BIND_SERVICE` |
| `no-new-privileges` | Bloquea la escalada vía binarios setuid |
| `pids_limit`, `mem_limit`, `cpus` | Contienen fork bombs y el consumo de recursos |

## Probar

```bash
docker compose up -d --build
docker compose exec api id                      # uid=1000(node)
docker compose exec api touch /app/src/x.js     # Read-only file system
docker inspect --format '{{.State.Health.Status}}' $(docker compose ps -q api)
docker compose down
```

## Lo que todavía falta

- La base sigue referenciada por un tag mutable.
- La imagen todavía trae shell y gestor de paquetes.
