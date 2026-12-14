# Node.js best practices

Node.js-specific additions to the [general practices](../README.md). Each file extends the general file with the same name; read that one first.

**Frameworks first:** library suggestions here (e.g. zod, pino, express middleware) are for plain Node. In a framework such as NestJS, use its official equivalents first: `ValidationPipe` with class-validator DTOs for validation, `HttpException` and exception filters for errors, its logger and config modules. Reach for these libraries only where the framework has no answer, or when the project has already chosen them.

- [architecture.md](architecture.md)
- [error-handling.md](error-handling.md)
- [code-style.md](code-style.md)
- [testing.md](testing.md)
- [production.md](production.md)
- [security.md](security.md)
- [performance.md](performance.md)
- [docker.md](docker.md)

Adapted from [Node.js Best Practices](https://github.com/goldbergyoni/nodebestpractices) by Yoni Goldberg and contributors, licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Details: `.agents/THIRD_PARTY_NOTICES.md`.
