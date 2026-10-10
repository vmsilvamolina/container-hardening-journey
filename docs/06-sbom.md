# Paso 6: SBOM y provenance

Una imagen endurecida no alcanza: también hay que poder **demostrar qué tiene adentro y cómo se construyó**.

- **SBOM** (Software Bill of Materials): el inventario de paquetes, tanto del SO como de npm.
- **Provenance** (SLSA): quién, cuándo, desde qué contexto y con qué parámetros se buildeó la imagen.

BuildKit genera los dos y los adjunta a la imagen como *attestations* in-toto, dentro del mismo índice OCI.

## Archivos nuevos

- `docker-bake.hcl`: la definición del build, la misma para local y para CI. Activa `type=sbom` y `type=provenance,mode=max`.
- `Makefile`: atajos.

```bash
make registry      # registry local en localhost:5001 (en macOS el 5000 lo ocupa AirPlay)
make push-local    # build + attestations + push
make attestations  # ver el SBOM y la provenance adjuntos
make sbom          # exportar a ./sbom (SPDX de BuildKit + CycloneDX de Trivy)
make scan          # trivy sobre la imagen publicada
make lint          # hadolint (pinneado por digest)
```

> Las attestations solo se conservan al hacer **push** a un registry, o si el engine usa el *containerd image store*. Con `docker build --load` sobre el store clásico se pierden.

## Inspeccionar

```bash
# El índice tiene dos manifests: la imagen y el attestation-manifest
docker buildx imagetools inspect localhost:5001/hardening-journey:dev --raw | jq '.manifests[] | {platform, annotations}'

# Paquetes del SBOM
docker buildx imagetools inspect localhost:5001/hardening-journey:dev --format '{{ json .SBOM.SPDX }}' | jq '.packages | length'
```

## Dos SBOMs, dos herramientas

| Fuente | Formato | Comentario |
|---|---|---|
| BuildKit (`attest type=sbom`) | SPDX | Generado durante el build, viaja con la imagen |
| `trivy image --format cyclonedx` | CycloneDX | Útil para importar en Dependency-Track o comparar scanners |

Comparar los dos es un buen ejercicio: no siempre detectan exactamente los mismos paquetes.

## Ajuste de este paso

hadolint marcó `DL3066` porque el usuario no era numérico. Se cambió a `USER 1000:1000`: con un UID numérico, `runAsNonRoot` de Kubernetes puede verificar que no es root.
