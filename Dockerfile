# syntax=docker/dockerfile:1

# Docker Hardened Images (dhi.io, requires `docker login dhi.io`).
# Bases pinned by digest: the tag is kept for humans, the digest is what gets
# pulled. Bump it on purpose (Dependabot/Renovate), never by accident.

# ---- deps: -dev variant has a shell and npm, runs as root ----
FROM dhi.io/node:26-dev@sha256:fbc0bce3d04ff9ae11a31c19359d919344a10264ddf2f249c705f51b6398a806 AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force

# ---- runtime: no shell, no npm, non-root (uid 1000) by default ----
FROM dhi.io/node:26@sha256:b1ccd655383121a22864503a1955176da45e0c674ccf47e7e9cc4a29bf264860 AS runtime
ENV NODE_ENV=production \
    PORT=3000
WORKDIR /app

# Files owned by root and read-only for the app user: the process cannot
# rewrite its own code or dependencies.
COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src

# Already the image default (node, uid 1000). Numeric on purpose: Kubernetes
# runAsNonRoot can only verify a numeric UID.
USER 1000:1000

EXPOSE 3000
# Exec form is mandatory here: there is no /bin/sh to run a shell-form command
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD ["node", "src/healthcheck.js"]
CMD ["node", "src/server.js"]
