# No runtime dependencies: the server uses only Node's standard library,
# including the built-in SQLite driver (node:sqlite).

# The style, installed from its release tag and copied into public/ as bridgewater.json says.
# Only this stage installs anything; the runtime image below still has no dependencies.
FROM node:24-alpine AS brand
WORKDIR /app
COPY package.json package-lock.json bridgewater.json ./
RUN npm ci --no-audit --no-fund --ignore-scripts && npx bridgewater-copy

FROM node:24-alpine
ARG APP_VERSION=dev
ENV NODE_ENV=production \
    APP_VERSION=$APP_VERSION \
    PORT=3000 \
    HOST=0.0.0.0 \
    DB_FILE=/data/timeoff.sqlite \
    NODE_NO_WARNINGS=1
WORKDIR /app
COPY package.json ./
COPY server ./server
COPY scripts/import-sheet.js ./scripts/import-sheet.js
COPY public ./public
COPY --from=brand /app/public ./public
# Runs as any uid (Unraid uses 99:100); only /data must be writable.
RUN mkdir -p /data && chmod 777 /data
USER node
EXPOSE 3000
VOLUME ["/data"]
# Sablier's blocking strategy waits on this before letting the first request through.
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s \
  CMD wget -qO- http://127.0.0.1:3000/healthz >/dev/null || exit 1
CMD ["node", "server/index.js"]
