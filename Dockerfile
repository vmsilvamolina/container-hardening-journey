# syntax=docker/dockerfile:1

# Docker Hardened Images (dhi.io, requires `docker login dhi.io`).
# Bases pinned by digest: the tag is kept for humans, the digest is what gets
# pulled. Bump it on purpose (Dependabot/Renovate), never by accident.

# ---- deps: -dev variant has a shell and npm, runs as root ----
FROM dhi.io/node:24-dev@sha256:d84925dc42465d8b72583a59c1b80a9b213423085d1bbaa8f67cf1d4cb1b2ada AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force

# ---- runtime: no shell, no npm, non-root (uid 1000) by default ----
FROM dhi.io/node:24@sha256:f7e65eb7a845b59e20d70df0e509cb7af84ce0249d5ba050916905025085eb68 AS runtime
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
