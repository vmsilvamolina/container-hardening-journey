# syntax=docker/dockerfile:1

# Base pinned by digest: the tag is kept for humans, the digest is what gets
# pulled. Bump it on purpose (Dependabot/Renovate), never by accident.

# ---- deps: install production dependencies only ----
FROM node:24-slim@sha256:115c0283a4266dd3efe6c0cd3841738842d8fd66fb8b4fd2eebbaee2ff7d27b8 AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

# ---- runtime ----
FROM node:24-slim@sha256:115c0283a4266dd3efe6c0cd3841738842d8fd66fb8b4fd2eebbaee2ff7d27b8 AS runtime
ENV NODE_ENV=production \
    PORT=3000
WORKDIR /app

# Files owned by root and read-only for the app user: the process cannot
# rewrite its own code or dependencies.
COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src

# Unprivileged user shipped with the official node images (uid 1000)
USER node

EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD ["node", "src/healthcheck.js"]
CMD ["node", "src/server.js"]
