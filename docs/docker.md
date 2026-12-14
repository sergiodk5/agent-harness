# Docker

- **Use multi-stage builds.** Build with the full toolchain, then ship only the runtime artifacts.
- **Start the app process directly as PID 1**, not through wrapper scripts, so signals reach it. Use an init such as `tini` if needed.
- **Let the orchestrator handle replication and restarts.** No in-container process managers.
- **Use `.dockerignore`** for secrets and dev artifacts, and `COPY` explicit paths instead of the whole context.
- **Ship without dev dependencies or package-manager caches.**
- **Handle SIGTERM** and shut down gracefully; containers are stopped routinely.
- **Set memory limits** on the container, and align the runtime's heap limit just below it.
- **Order layers for caching**: rarely changing steps first, app code last.
- **Pin base images by digest, and keep the readable tag next to it** (`node:24.1-slim@sha256:…`). Docker resolves the digest and ignores the tag, so let a bot such as Dependabot or Renovate update the pair. Tags like `latest` can change under you.
- **Build and run on the same runtime version.** Define it once as a build argument and use it in every stage.
- **Compile in an early stage and copy the result.** Install and build dependencies before copying your own source, so editing a source file doesn't rebuild them, and no compiler reaches the final image.
- **Prefer small base images** (slim, alpine, distroless).
- **Never pass secrets as build args.** Use BuildKit secrets, or a multi-stage build that discards them.
- **Scan the final image**, OS packages included, before deploying.
- **Lint Dockerfiles**, for example with hadolint.
- **Run as non-root.**
