# Node.js: Docker

Extends [../docker.md](../docker.md).

- **Start with `CMD ["node", "server.js"]`**, not `npm start`. npm doesn't forward SIGTERM, which leads to zombie processes and hard kills.
- **No PM2 or `node:cluster` in containers.** Let the orchestrator replicate processes.
- **Production dependencies only:** `npm ci --omit=dev` in the final stage, then `npm cache clean --force`.
- **Memory:** set `--max-old-space-size` slightly below the container's memory limit.
- **Layer caching:** `COPY package*.json` then `RUN npm ci` before `COPY . .`.
- **Base images:** `node:<lts>-slim`, `node:<lts>-alpine`, or distroless, pinned by version or digest.
- **Private registry tokens:** mount `.npmrc` with `RUN --mount=type=secret,id=npmrc`. Never use `ARG NPM_TOKEN`.
- **Non-root:** use the built-in `node` user (`USER node`).

```dockerfile
FROM node:22-slim AS build
WORKDIR /app
COPY package*.json ./
RUN --mount=type=secret,id=npmrc,target=/root/.npmrc npm ci
COPY . .
RUN npm run build && npm prune --omit=dev

FROM node:22-slim
ENV NODE_ENV=production
WORKDIR /app
USER node
COPY --chown=node:node --from=build /app/node_modules ./node_modules
COPY --chown=node:node --from=build /app/dist ./dist
# heap ~90% of a 512MB container limit
CMD ["node", "--max-old-space-size=460", "dist/server.js"]
```
