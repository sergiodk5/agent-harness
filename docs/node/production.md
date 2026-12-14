# Node.js: production

Extends [../production.md](../production.md).

- **Set `NODE_ENV=production`.** Many packages enable optimizations based on it.
- **Use an LTS (even-numbered) Node release.**
- **Commit `package-lock.json`** and install with `npm ci`, which fails if the lockfile and `package.json` disagree.
- **Node uses one CPU core per process.** Run one process per core via orchestrator replicas; on bare metal use systemd or `node:cluster`.
- **Memory:** V8 has a default heap cap. Monitor `process.memoryUsage()` and set `--max-old-space-size` to match the host or container.
- **Monitor event-loop lag** (`perf_hooks.monitorEventLoopDelay`) alongside standard metrics.
- **Request context:** use `AsyncLocalStorage` (`node:async_hooks`) to carry the transaction ID into every log line without passing it around.
- **Don't serve static files from Node**; use nginx, S3, or a CDN. Server-side rendering is the exception.
- **Hunt blocking calls** with `--trace-sync-io`.
