# Node.js: error handling

Extends [../error-handling.md](../error-handling.md).

- **Use async/await with try/catch**, not callbacks.
- **Extend `Error`:** `class AppError extends Error { constructor(name, message, isCatastrophic) {…} }`. Enforce this with the `no-throw-literal` ESLint rule (or `@typescript-eslint/only-throw-error`).
- **Register global handlers** that route to the central error handler:
  ```js
  process.on('unhandledRejection', (reason) => { throw reason; });
  process.on('uncaughtException', (error) => {
    errorHandler.handle(error);
    if (!errorHandler.isTrustedError(error)) process.exit(1);
  });
  ```
- **Write `return await`** inside `try` blocks and async functions, to keep full async stack traces.
- **try/catch doesn't catch EventEmitter or stream errors.** Always attach `.on('error', …)`. For async listeners, create the emitter with `{ captureRejections: true }`. Prefer `stream.pipeline()` over `.pipe()`.
- **Validate input** with `zod`, `ajv`, or `typebox`.
- **Loggers:** `pino` (fast, JSON) or `winston`. Never use `console.log` in app code.
- **Express 4 async routes:** wrap handlers or use `express-async-errors`, otherwise rejections crash the process. Express 5 handles rejected promises natively.
