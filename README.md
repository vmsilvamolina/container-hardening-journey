# hardening-journey

[![security](https://github.com/vmsilvamolina/container-hardening-journey/actions/workflows/security.yml/badge.svg)](https://github.com/vmsilvamolina/container-hardening-journey/actions/workflows/security.yml)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/vmsilvamolina/container-hardening-journey/badge)](https://scorecard.dev/viewer/?uri=github.com/vmsilvamolina/container-hardening-journey)

API mínima en Node.js + Express que se usa para mostrar, **paso a paso y con un commit por paso**, cómo endurecer una imagen de contenedor: desde un Dockerfile naive hasta una imagen hardened, con SBOM, firmada y con CI de seguridad.

Material para el curso de DevOps (módulo de containers / DevSecOps). Toma ideas de lo que vienen publicando varios Docker Captains: Mohammad-Ali A'râbi (*Docker Commandos*, *Docker Security Dispatch*), Vladimir Mikhalev (*de Scout D a Scorecard 7.8*) y Bret Fisher (*silent rebuilds*).

## El recorrido

Cada paso es un tag de git. Para ver uno: `git checkout <tag>`. Para comparar dos: `git diff step-02-multistage step-03-nonroot -- Dockerfile`.

| Tag | Paso | Doc |
|---|---|---|
| `step-00-app` | App base con tests | — |
| `step-01-naive` | Dockerfile naive | [docs/01-naive.md](docs/01-naive.md) |
| `step-02-multistage` | Multi-stage + `node:24-slim` + `.dockerignore` | [docs/02-multistage.md](docs/02-multistage.md) |
| `step-03-nonroot` | `USER node`, healthcheck sin curl, compose con read-only, `cap_drop`, `no-new-privileges` | [docs/03-nonroot.md](docs/03-nonroot.md) |
| `step-04-pinned` | Base pinneada por digest | [docs/04-pinned.md](docs/04-pinned.md) |
| `step-05-dhi` | Docker Hardened Images (sin shell, sin npm) | [docs/05-dhi.md](docs/05-dhi.md) |
| `step-06-sbom` | SBOM + provenance SLSA con buildx bake | [docs/06-sbom.md](docs/06-sbom.md) |
| `step-07-signing` | Firma con cosign (clave local, sin Rekor) | [docs/07-signing.md](docs/07-signing.md) |
| `step-08-scorecard` | CI de seguridad, Dependabot, SECURITY.md, OpenSSF Scorecard | [docs/08-scorecard.md](docs/08-scorecard.md) |

## Resultados

Salida de `scripts/measure.sh` (buildea cada tag y lo escanea con Trivy):

| Tag | Base | Tamaño | CVEs (total) | HIGH+CRITICAL | Usuario | Shell |
|---|---|---|---|---|---|---|
| `step-01-naive` | `node:24` | 1.64GB | 5526 | 827 | root | sí |
| `step-02-multistage` | `node:24-slim` | 355MB | 294 | 50 | root | sí |
| `step-03-nonroot` | `node:24-slim` | 355MB | 294 | 50 | node | sí |
| `step-04-pinned` | `node:24-slim@sha256:…` | 355MB | 294 | 50 | node | sí |
| `step-05-dhi` | `dhi.io/node:24-dev` → `dhi.io/node:24` | 193MB | 43 | 0 | node | no |
| `step-06-sbom` … `step-08` | ídem | 193MB | 43 | 0 | 1000:1000 | no |

> Los números dependen de la base de datos de Trivy y de cuándo se buildeen las imágenes con tag mutable (pasos 1 a 3). Volvé a correr `scripts/measure.sh` para obtener los actuales. Las DHI publican VEX: con `trivy image --vex …` o con Docker Scout, el total del paso 5 baja todavía más.

Lo que muestra la tabla:

- **Pasos 1 a 2**: elegir bien la base es, lejos, la mejora más grande (−94 % de CVEs).
- **Pasos 3 y 4** no mueven los CVEs, pero reducen el **impacto** (non-root) y la **incertidumbre** (digest).
- **Paso 5** elimina los HIGH/CRITICAL y la shell.
- **Pasos 6 a 8** no cambian la imagen: agregan **verificabilidad** y **automatización**.

> La tabla mide los tags, que quedan fijos en Node 24. Después del paso 8, Dependabot propuso el salto a `dhi.io/node:26` (PR #1) y se mergeó con el CI en verde: HEAD ya usa Node 26. Es el paso 8 funcionando.

## Requisitos

- Docker con buildx. Para las attestations hace falta el containerd image store o hacer push a un registry.
- `docker login dhi.io` a partir del paso 5.
- `trivy`, `jq`, `cosign` (paso 7) y, opcionalmente, `gitleaks` y `scorecard`.

## Uso rápido (HEAD)

```bash
npm ci && npm test
make help
make lint build                    # hadolint + imagen local
make registry push-local           # registry en localhost:5001 + push con SBOM/provenance
make attestations sbom scan
COSIGN_PASSWORD="" cosign generate-key-pair   # una sola vez (si no existe cosign.key)
make sign verify
docker compose up -d               # runtime endurecido
```

## Endpoints

| Método | Ruta      | Descripción              |
|--------|-----------|--------------------------|
| GET    | `/`       | Nombre y mensaje         |
| GET    | `/health` | Estado y uptime (en s)   |

## Ideas para seguir

- Firma keyless en CI (Fulcio + Rekor) y `verifyImages` de Kyverno en el clúster.
- Perfil seccomp mínimo generado a partir de las syscalls reales.
- Comparar SBOMs: BuildKit (SPDX) vs Trivy (CycloneDX) vs Syft.
- Escanear el historial con distintas herramientas y comparar resultados por fecha de commit.
