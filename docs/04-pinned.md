# Paso 4: pin de la imagen base por digest

```dockerfile
FROM node:24-slim@sha256:115c0283a4266dd3efe6c0cd3841738842d8fd66fb8b4fd2eebbaee2ff7d27b8 AS runtime
```

## Por qué

Un tag como `node:24-slim` es un **puntero mutable**. Las imágenes oficiales se reconstruyen seguido (parches de Debian, nuevas versiones menores de Node) y el tag pasa a apuntar a otra imagen sin que nada cambie en tu repo. Bret Fisher llama a esto **silent rebuilds**:

- El mismo commit buildeado dos días distintos puede dar imágenes distintas.
- Un bug o una regresión pueden "aparecer" sin que nadie haya tocado el código.
- Si alguien compromete el registry o el tag, el build lo toma igual.

El **digest** (`sha256:…`) identifica el contenido exacto: es inmutable.

## Cómo obtenerlo

```bash
docker buildx imagetools inspect node:24-slim | grep Digest
# o, con la imagen ya descargada:
docker image inspect node:24-slim --format '{{index .RepoDigests 0}}'
```

El digest del índice multi-arquitectura sirve para amd64 y arm64.

## El costo: hay que actualizarlo a propósito

Pinnear sin actualizar significa quedarse con CVEs viejos. La solución es automatizar el bump con **Dependabot** o **Renovate**, que abren un PR cuando cambia el digest (se configura en el paso 8). El tag queda escrito junto al digest para que un humano sepa qué versión es.

## Probar

```bash
docker build -t hardening-journey:04-pinned .
docker buildx imagetools inspect node:24-slim   # comparar el digest actual con el del Dockerfile
```
