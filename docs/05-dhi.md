# Paso 5: migrar a Docker Hardened Images (DHI)

Desde diciembre de 2025 el catálogo de [Docker Hardened Images](https://docs.docker.com/dhi/) es gratis (Apache 2.0). Son imágenes mínimas, parcheadas de forma continua, y vienen con SBOM, provenance, VEX y firma.

```dockerfile
FROM dhi.io/node:24-dev@sha256:… AS deps      # build: shell + npm, root
FROM dhi.io/node:24@sha256:…     AS runtime   # runtime: sin shell, sin npm, uid 1000
```

## Requisito

```bash
docker login dhi.io   # Docker ID + contraseña o PAT (en una terminal interactiva)
```

## Variantes

| Tag | Uso | Shell / npm | Usuario |
|---|---|---|---|
| `dhi.io/node:24-dev` | Stage de build | Sí | root |
| `dhi.io/node:24` | Runtime | **No** | `node` (1000) |

También existen variantes `-fips` y `-alpine`. Ver el catálogo en `hub.docker.com/hardened-images/catalog/dhi/node`.

## Cambios en el Dockerfile

- El **`HEALTHCHECK` en forma exec es obligatorio**: no hay `/bin/sh` para interpretar la forma shell. El `src/healthcheck.js` del paso 3 sigue funcionando sin cambios.
- **`npm ci --ignore-scripts`**: no se ejecutan los scripts `postinstall` de las dependencias durante el build. Es una mitigación barata contra paquetes comprometidos (tipo Shai-Hulud).
- `USER node` queda explícito aunque ya sea el default de la imagen, para que linters y revisores lo vean.

## Verificar lo que dice la imagen

```bash
docker run --rm --entrypoint sh hardening-journey:05-dhi      # exec: "sh": not found
docker run --rm --entrypoint npm hardening-journey:05-dhi     # exec: "npm": not found

# Attestations firmadas por Docker (requiere docker scout)
docker scout attest list dhi.io/node:24
```

Para verificar firmas y attestations de la base con cosign, seguir https://docs.docker.com/dhi/how-to/verify/.

## Debug sin shell

Como la imagen no tiene shell, no se puede hacer `docker exec -it … sh`. Las alternativas son `docker debug` (Docker Desktop) o un contenedor efímero que comparta el namespace de procesos:

```bash
docker run --rm -it --pid=container:<id> --network=container:<id> busybox sh
```

## Probar

```bash
docker build -t hardening-journey:05-dhi .
trivy image hardening-journey:05-dhi
```
