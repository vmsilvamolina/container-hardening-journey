# Paso 2: multi-stage y runtime slim

Se separa la instalación de dependencias de la imagen final, y se cambia la base `node:24` por `node:24-slim`.

## Cambios

- **`node:24-slim`**: Debian mínimo, sin toolchain. La imagen baja de ~1.6 GB a ~350 MB.
- **Multi-stage**: el stage `deps` resuelve `node_modules` y la imagen final solo copia el resultado.
- **`npm ci --omit=dev`**: instala exactamente lo que dice el lockfile, sin las dependencias de test (supertest no llega a producción).
- **Copia selectiva** (`COPY src ./src`) y **`.dockerignore`**: nada de `.git`, `.env`, tests ni docs.
- **Orden de capas**: primero `package*.json` y después el código. Si solo cambia el código, la capa de dependencias se reutiliza desde la caché.
- **`CMD` en forma exec** (`["node", "src/server.js"]`): node es PID 1 y recibe SIGTERM, así el apagado es ordenado.
- **`NODE_ENV=production`**.

## Lo que todavía falta

- Sigue corriendo como **root**.
- El tag `24-slim` sigue siendo mutable.
- La base sigue trayendo `bash`, `apt` y paquetes de Debian que la app no usa.

## Probar

```bash
docker build -t hardening-journey:02-multistage .
docker image ls hardening-journey
trivy image hardening-journey:02-multistage
```
