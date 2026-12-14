# Node.js: code style

Extends [../code-style.md](../code-style.md).

- **Tooling:** ESLint plus Prettier, with Node plugins: `eslint-plugin-n`, `eslint-plugin-security`, and a test-framework plugin (`eslint-plugin-jest`, `eslint-plugin-vitest`, `eslint-plugin-mocha`).
- **Bindings:** `const` by default, `let` when you must reassign, never `var`.
- **Equality:** use `===` and `!==`, never `==`.
- **Imports:** `import`/`require` at the top of the file, never inside functions (the one exception is deliberate lazy loading for startup cost).
- **Built-in modules:** import them with the `node:` protocol, e.g. `import fs from 'node:fs'`.
- **Arrow functions** for callbacks; they keep lexical `this`.
- **Name functions** for readable heap snapshots and flame graphs.
