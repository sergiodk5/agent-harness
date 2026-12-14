# Node.js: performance

Extends [../performance.md](../performance.md).

- **Never block the event loop.** Avoid sync APIs (`fs.readFileSync`, `crypto.pbkdf2Sync`) in request paths, and avoid heavy loops or JSON on large payloads. Move CPU work to `worker_threads`, a child process, or another service.
- **Prefer native methods over lodash/underscore** (`Array.prototype.map/filter/find`, `Object.entries`, `structuredClone`, and so on). The `eslint-plugin-you-dont-need-lodash-underscore` plugin flags replaceable calls.
- **Profile** with `node --cpu-prof`, `--heap-prof`, Chrome DevTools (`--inspect`), or clinic.js.
