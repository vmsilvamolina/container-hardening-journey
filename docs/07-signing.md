# Paso 7: firma de la imagen con cosign

El SBOM dice qué hay adentro de la imagen. La firma garantiza que **la imagen que corre es la misma que publicaste vos** y que nadie la cambió en el camino.

## Setup (una vez)

```bash
brew install cosign
COSIGN_PASSWORD="" cosign generate-key-pair   # cosign.key (gitignored) + cosign.pub (commiteado)
```

> La clave del lab no tiene contraseña. En un entorno real, la clave privada va con contraseña en un KMS o vault, o directamente se usa **firma keyless** (OIDC de GitHub + Fulcio + Rekor).

## Firmar y verificar

```bash
make registry && make push-local
make sign      # scripts/sign.sh: resuelve el digest y firma imagen@sha256:...
make verify    # scripts/verify.sh: valida contra cosign.pub
```

### Por qué se firma por digest

Un tag se puede mover después de firmar, y la firma quedaría "colgando" de otra imagen. `sign.sh` resuelve el tag a su digest con `docker buildx imagetools inspect` y firma ese digest.

### Por qué no se sube nada a Rekor

Rekor es un *transparency log* **público**: lo que se sube ahí queda visible para siempre. Como este repo es solo local:

- **cosign v3** deprecó `--tlog-upload=false`. En su lugar se usa `--signing-config .sigstore/signing-config.offline.json`, una configuración sin Rekor, TSA ni Fulcio, generada con `cosign signing-config create --out …`.
- Al verificar se usa `--insecure-ignore-tlog`. cosign avisa que es inseguro, y tiene razón: sin log de transparencia no hay auditoría pública de la firma.

## Dónde queda la firma

cosign v3 guarda la firma como **OCI referrer** de la imagen (el mismo mecanismo que usa la API de referrers de OCI 1.1):

```bash
cosign tree --allow-http-registry localhost:5001/hardening-journey:dev
```

## Prueba negativa

```bash
docker buildx bake --set app.tags=localhost:5001/hardening-journey:unsigned --push
scripts/verify.sh localhost:5001/hardening-journey:unsigned
# Error: no signatures found
```

## Siguiente nivel (fuera del alcance local)

- **Keyless en CI**: `cosign sign --yes <img>@<digest>` dentro de GitHub Actions con `id-token: write`.
- **Admission control**: Kyverno `verifyImages` o Sigstore policy-controller, para que el clúster rechace imágenes sin firma.
