---
paths:
  - "**/Dockerfile*"
  - "**/*.dockerfile"
  - "**/.dockerignore"
  - "**/docker-compose*.y*ml"
  - "**/compose*.y*ml"
---

# Docker

- Multi-stage builds; final stage has runtime artifacts only (no dev deps, no package-manager cache).
- Pin base images by version or digest, never `latest`; prefer slim/alpine/distroless.
- Order layers: dependency manifests + install before copying app code.
- `.dockerignore` for secrets and dev artifacts; `COPY` explicit paths.
- Never pass secrets via `ARG`/`ENV`; use BuildKit `--mount=type=secret`.
- Run as a non-root user; start the app process directly so it receives SIGTERM, and shut down gracefully.
- No in-container process managers; the orchestrator handles replication and restarts.

Details: `docs/docker.md`.
