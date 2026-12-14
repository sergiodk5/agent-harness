# Convention checklist

Each dimension is a genuine fork: the stack offers several valid approaches and the choice changes what the next agent writes. Hints are starting points; translate them to the stack's idioms and read matched files before deciding. Rows tagged **(architecture)** are the highest-signal: record presence and deliberate absence.

## Contents
- A. Input and validation
- B. HTTP layer and routing
- C. Authorization
- D. Data access and models
- E. Architecture and organization
- F. Errors and logging
- G. Database and migrations
- H. Testing
- I. API responses
- J. Frontend
- K. Language idioms

## A. Input and validation
1. Validation entry point: inline in handlers vs dedicated request/schema classes vs a validation library (zod, FormRequest, strong params + model validations).
2. Custom validation rules: rule objects vs inline closures vs global registration.
3. Input access: typed getters/parsed DTOs vs raw request fields.
4. Validation messages: centralized locale files vs per-class overrides.

## B. HTTP layer and routing
5. Controller shape: single-action vs resource/RESTful vs multi-method.
6. **(architecture)** Business-logic location: fat controllers vs delegated to actions/services/use-cases/jobs.
7. Route handlers: closures vs controller classes; route file organization (per domain vs single file).
8. Middleware attachment: route/group level vs controller level vs decorators/attributes.
9. Entity loading: implicit binding/injection vs manual lookup in handlers.
10. Rate limiting: named policies vs inline limits.

## C. Authorization
11. Authorization home: policy classes vs gates/abilities vs inline checks vs middleware/guards.
12. Call site: controller-level vs middleware vs service layer vs view/template checks.

## D. Data access and models
13. Mass-assignment/over-posting protection: allowlist vs blocklist vs explicit DTO mapping.
14. **(architecture)** Data layer: ORM directly in controllers vs repositories vs query objects vs services.
15. Primary keys: auto-increment vs UUID vs ULID (and public vs internal IDs).
16. Reusable query logic: model scopes vs builder/query classes vs repository methods.
17. Model lifecycle hooks: observers/subscribers vs model callbacks vs domain events.
18. Relation loading posture: explicit per-query eager loading vs model-level defaults; lazy-loading guards.
19. Soft deletes vs hard deletes; audit/timestamp columns.

## E. Architecture and organization
20. **(architecture)** Action/service structure and invocation method (`handle` / `execute` / `__invoke` / `call`).
21. **(architecture)** DTOs: library-based vs plain readonly/immutable classes vs arrays/plain objects.
22. Dependency acquisition: constructor injection vs container/service-locator calls vs module singletons.
23. **(architecture)** Decoupling: events + listeners/queues vs direct calls.
24. **(architecture)** Layout: framework default skeleton vs domain/module/feature folders.
25. Enums: native enums vs constants vs string unions; where they live.
26. Global helpers vs facades/static access vs injected services.
27. Configuration access: typed config object vs raw env reads vs framework config helper.

## F. Errors and logging
28. Error types: custom hierarchy (by cause) vs framework exceptions vs plain errors.
29. Where errors map to responses: central handler vs per-exception render methods vs per-controller.
30. Logging: structured context fields, logger injection vs global logger, log levels in use.

## G. Database and migrations
31. Foreign keys: DB-level constraints vs app-level only; helper style.
32. Migration reversibility: real `down`/rollback logic vs forward-only.
33. Enum storage: DB enum type vs string + app-level enum.
34. Transactions: closure/callback helper vs manual begin/commit/rollback; where they live.
35. Idempotent writes: upsert/find-or-create vs find-then-save.

## H. Testing
36. Framework and style (e.g. Pest vs PHPUnit, Jest vs Vitest, RSpec vs Minitest; BDD vs xUnit).
37. DB reset strategy: transactions vs truncation vs re-migrate.
38. Test data: factories vs fixtures vs manual inserts; shared seed/reference data separately.
39. Doubles: mocks/spies of own classes vs real integration vs fakes of framework services.
40. Test layout and naming: co-located vs `tests/` tree; feature vs unit split; describe/it naming scheme.
41. Endpoint assertions: full JSON match vs fragments vs fluent/schema assertions.

## I. API responses
42. Response shape: resource/serializer classes vs manual JSON vs returning models directly.
43. Relations in responses: conditional inclusion guards vs unconditional access.
44. Pagination: offset vs cursor vs simple; record only stable per-endpoint-type policies.
45. Error response envelope and status code conventions.
46. URL generation: named routes vs hard-coded paths.

## J. Frontend
47. Stack: server-rendered templates vs SPA vs hybrid (Inertia, Hotwire, Livewire).
48. Component composition: class vs function components; partials/includes vs components.
49. State management: global store vs local state vs server state library.
50. Styling: utility CSS vs CSS modules vs styled components; design tokens.
51. i18n: key-based vs sentence keys; where strings live.

## K. Language idioms
52. Iteration: collection pipelines vs loops.
53. Strings: fluent string helpers vs static helpers vs native functions.
54. Dates: library and mutability policy (immutable vs mutable), construction style.
55. Null handling: optional chaining/null objects vs explicit guards; result/either types vs exceptions.
56. Imports: absolute aliases vs relative paths; barrel/index files.
