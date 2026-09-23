# Paso 1: Dockerfile naive

El típico Dockerfile del "funciona en mi máquina". Funciona, pero comete casi todos los errores comunes.

```dockerfile
FROM node:24
WORKDIR /app
COPY . .
RUN npm install
EXPOSE 3000
CMD npm start
```

## Problemas

| Problema | Por qué importa |
|---|---|
| `node:24` es la imagen **full** (Debian + toolchain) | Pesa más de 1 GB y trae compiladores, `git`, `curl`, etc. Más paquetes significa más CVEs y más herramientas para un atacante |
| Tag mutable (`24`) | La misma etiqueta apunta a imágenes distintas con el tiempo. El build no es reproducible |
| `COPY . .` sin `.dockerignore` | Se copian `node_modules` del host, `.git`, archivos `.env` y todo lo demás |
| `npm install` | Instala también las `devDependencies` y puede modificar el lockfile. En CI corresponde usar `npm ci` |
| Corre como **root** | Si alguien escapa de la app, queda como root dentro del contenedor |
| `CMD npm start` (forma shell) | `npm` y `sh` quedan como PID 1, y las señales (SIGTERM) no le llegan bien a node |
| Sin `HEALTHCHECK` | El orquestador no sabe si la app está viva |

## Probar

```bash
docker build -t hardening-journey:01-naive .
docker run --rm -p 3000:3000 hardening-journey:01-naive
docker image ls hardening-journey:01-naive
docker run --rm hardening-journey:01-naive whoami   # root
trivy image hardening-journey:01-naive
```
