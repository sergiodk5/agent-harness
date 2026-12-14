# Node.js: architecture

Extends [../architecture.md](../architecture.md).

- **Make each shared library a real package**: `libraries/logger/package.json` with its own `exports`. Consume it through workspaces (npm/pnpm/yarn) or TS path aliases, or publish it.
- **Config:** load, type, and validate with `zod`, `convict`, or `env-var`. Fail at boot on invalid config.
- **Framework choice**:
  - **Nest.js**: OOP style, large apps that can't be split into autonomous components.
  - **Fastify**: reasonably sized components (microservices) built on plain Node mechanics.
  - **Express** or **Koa**: minimal, with the largest ecosystem.
- **TypeScript:** type signatures and data shapes; avoid advanced type gymnastics unless needed.
- **Module entry points:** use the `package.json` `"exports"` field (ESM), or `main` / root `index.js` (CJS). Consumers never deep-import.
