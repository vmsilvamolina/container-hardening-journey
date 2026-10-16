# Paso 8: CI de seguridad, Dependabot y OpenSSF Scorecard

Con la imagen endurecida, el siguiente paso es **automatizar** todo para que no se degrade con el tiempo.

## Archivos nuevos

| Archivo | Qué hace |
|---|---|
| `.github/workflows/security.yml` | Corre tests, hadolint, gitleaks (historial completo), Trivy fs/config/secret y Trivy sobre la imagen. Falla con HIGH/CRITICAL que tengan fix |
| `.github/workflows/scorecard.yml` | Ejecuta [OpenSSF Scorecard](https://scorecard.dev) y sube el resultado como SARIF |
| `.github/dependabot.yml` | Abre PRs para npm, los **digests** de los `FROM` y los **SHAs** de las actions |
| `SECURITY.md` | Política de reporte de vulnerabilidades |

## Buenas prácticas aplicadas en los workflows

- **Actions pinneadas por SHA** (`uses: actions/checkout@3d3c42e… # v7.0.1`). Un tag de una action se puede mover, como pasó con `tj-actions/changed-files` en 2025, y un SHA no. El comentario con la versión permite que Dependabot lo mantenga actualizado.
- **`permissions: contents: read`** a nivel workflow. Cada job pide solo lo que necesita (`security-events: write` para subir SARIF).
- **`persist-credentials: false`** en el checkout: el `GITHUB_TOKEN` no queda guardado en `.git/config`.
- **Herramientas en contenedores pinneados por digest** (hadolint, gitleaks): las mismas versiones local y en CI.
- **`npm ci --ignore-scripts`** también en CI.
- **Re-escaneo semanal (`schedule`)**: aparecen CVEs nuevos aunque el código no cambie.
- Para `docker login dhi.io` en CI se usan los secrets `DHI_USERNAME` y `DHI_TOKEN`, con un PAT de solo lectura.

## Qué checks de Scorecard mejora este repo

| Check | Cómo |
|---|---|
| Pinned-Dependencies | Actions por SHA, `FROM` por digest, `npm ci` con lockfile |
| Token-Permissions | `contents: read` por defecto |
| Dependency-Update-Tool | `dependabot.yml` |
| Security-Policy | `SECURITY.md` |
| SAST / Vulnerabilities | Trivy y SARIF en code scanning |
| Dangerous-Workflow | Sin `pull_request_target` ni interpolación de inputs no confiables |

Algunos checks dependen de GitHub y **no se pueden resolver localmente**: Branch-Protection, Code-Review, Maintained, Signed-Releases y CII-Best-Practices.

## Correrlo localmente

Este repo no tiene remote. Scorecard tiene un modo local con un subconjunto de checks:

```bash
brew install scorecard   # opcional
scorecard --local . --checks Pinned-Dependencies,Token-Permissions,Dangerous-Workflow,Binary-Artifacts
```

El resto de las herramientas, sin GitHub:

```bash
docker run --rm -v "$PWD:/repo" -w /repo rhysd/actionlint:latest   # sintaxis de workflows
gitleaks git . --redact                                             # secretos en el historial
trivy fs --scanners vuln,misconfig,secret --skip-dirs node_modules .
make lint scan
```

> **Ejercicio**: `trivy fs` va a marcar `cosign.key` como `AsymmetricPrivateKey` (HIGH), aunque esté en `.gitignore`, porque escanea el **filesystem**. `gitleaks git` no lo detecta porque escanea el **historial**. ¿Cuál de los dos usarías en un pre-commit hook y cuál en CI?
