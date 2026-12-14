# Node.js: security

Extends [../security.md](../security.md).

- **Lint:** use `eslint-plugin-security`. It catches `eval`, `child_process`, non-literal `require`/`fs` paths, and unsafe regexes.
- **Headers:** use `helmet`. For Express, `app.disable('x-powered-by')`.
- **Rate limiting:** `rate-limiter-flexible`, or `express-rate-limit` / `@fastify/rate-limit` for small apps.
- **Payload limits:** `express.json({ limit: '100kb' })`, or Fastify's `bodyLimit`.
- **Validation:** use `zod`, `ajv`, or `joi` schemas per route.
- **Queries:** Knex, Prisma, Sequelize, or Mongoose with parameters. Never build SQL with template strings.
- **Passwords:** `bcrypt`, or the built-in `crypto.scrypt`.
- **Constant-time comparison and random tokens:** `crypto.timingSafeEqual`, `crypto.randomBytes`, `crypto.randomUUID`.
- **Dynamic code is forbidden:** `eval`, `new Function`, and string arguments to `setTimeout`/`setInterval`.
- **ReDoS is fatal on a single thread.** Use `validator.js`, or check patterns with `safe-regex`.
- **No dynamic paths** from user input in `require()`, `import()`, or `fs.*`.
- **Sandboxing:** run untrusted code in a child process, a worker, or `isolated-vm`. The `node:vm` module is **not** a security boundary.
- **Child processes:** prefer `execFile` or `spawn` with an argument array over `exec`, which uses a shell.
- **Sessions:** change the default cookie name (`connect.sid`) and set `httpOnly`, `secure`, and `sameSite`.
- **Dependencies:** `npm audit` or Snyk in CI, and `npm outdated` or `npm-check-updates`.
- **Registry:** enable npm 2FA (`npm profile enable-2fa auth-and-writes`). Use a `"files"` allowlist in `package.json` (preferred over `.npmignore`), and check it with `npm pack --dry-run`.
