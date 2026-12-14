# Node.js: testing

Extends [../testing.md](../testing.md).

- **Pin the Node version** in `.nvmrc` or `.node-version` (nvm, fnm, Volta) and `engines` in `package.json`. Reuse it in CI and the Dockerfile.
- **Mock HTTP** with `nock` (in-process) or MSW; use Mock-Server/WireMock for out-of-process.
- **Test middleware in isolation** by stubbing `{ req, res, next }`, e.g. with `node-mocks-http`.
- **Random ports:** `server.listen(0)`, then read `server.address().port`.
- **Coverage:** `c8` or the built-in coverage in Vitest/Jest/`node --test`. Set thresholds in config.
- **Tagged subsets:** `--grep '#smoke'` (Mocha), `-t` (Jest/Vitest), or `--test-name-pattern` (`node --test`).
