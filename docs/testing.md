# Testing

## Contents
- What to test
- Seams and slices
- Naming and structure
- Assertions
- Test data and isolation
- Endpoint and security tests
- Suite performance
- Reviewing tests

## What to test
- **Test observable behavior and contracts.** A test must still pass after a refactor that keeps behavior the same.
- **Start with API/component (feature) tests** through the real entry point. Write pure unit tests only for logic that doesn't touch the framework.
- **Cover every decision you change**: each branch, validation, calculation, and authorization, plus its high-value failure modes. Test error paths, not only the happy path.
- **Test behavior changes**, not copy, styling, or layout-only changes.
- **Every bug fix ships a regression test that you have seen fail**: revert the fix, confirm the test fails, reapply.
- **Drive declarations through behavior.** For validation rules, relations, casts, and scopes, test what they do rather than asserting their text.
- **Test the code you wrote, not the code you use.** Leave framework behavior to the framework's own tests. The decision test: *would this test fail if our code were wrong, or only if the language, framework, or a package were broken?* Keep only the first kind. Don't test:
  - **Language and runtime built-ins**: sorting, date parsing, string methods, JSON serialization.
  - **Framework features**: that routing reaches a controller, that dependency injection resolves, that lifecycle hooks fire, that the validation engine rejects a type it's documented to reject, that the ORM saves and loads, that the migration API creates the columns you declared.
  - **Packages and SDKs**: that a hashing, validation, HTTP, or date library does what its docs say.
  - **Infrastructure**: that the database auto-increments ids or applies defaults, that a queue delivers, how connection or network failures behave inside the driver.
  - **Declarative configuration re-asserted as literals**: e.g. `expect(options.retry).toBe(3)`, job/queue options, framework settings. If the value is wrong, a behavior test catches it; the test only duplicates the declaration.
  - **Test scaffolding**: factories, fixtures, traits.
- **Do test the project's decisions on top of them.** Configuration counts when it changes behavior: a constrained relationship, a custom cast or scope, *your* validation rules and their boundaries (title 1–200 → test 200 and 201), authorization, queries and mappings, error handling, the behavior your schema causes (dependents deleted via cascade), and how your code is wired together, through the app's interface. For schema, one model-vs-migration drift check replaces column-by-column assertions.
- **Cover all five outcome types** of a flow:
  1. Response
  2. State change
  3. Outgoing call
  4. Queued message
  5. Observability (logs, metrics)
- **Keep every test that catches a distinct defect.** If two layers catch the same defect, trim the higher layer to one wiring case.
- **Architecture tests** ("every model extends X") are valid. Judge them by the convention they protect.
- **Use the tooling already installed.** Add test dependencies only when asked.

## Seams and slices
- **Agree the seams first.** Before writing tests for new work, list the public interfaces (seams) you'll test at and confirm them with the user. Effort then lands on critical paths instead of every edge case. Prefer existing seams, and the highest one that still isolates the behavior; often one is enough.
- **Test at the interface, never past it.** Tests that mock internal collaborators, call private methods, or verify by querying storage directly break on refactors that keep behavior the same.
- **Vertical slices, not horizontal.** One test → the minimal code to pass it → the next test, each a *tracer bullet* informed by the last. Writing all tests first tests imagined behavior and locks in structure before you understand the problem.
- **Red before green.** Watch each new test fail before writing the code that makes it pass; add nothing speculative.
- **Refactor in review, not in the loop.** The red → green cycle stays minimal; restructuring is a separate, test-protected step.

## Naming and structure
- **Name = result + condition**, e.g. `returns 401 when no token is provided`. Start with a result verb (returns, creates, rejects, forbids, dispatches, does not).
- **Include the exact status code** in names of API error tests.
- **Mirror the source layout**: the test file sits at the same relative path as the unit under test.
- **Arrange / Act / Assert**, with one action per test and blank lines between the sections.
- **A branch inside a test body means two tests.** Use parameterized cases when only the input differs, and give each case a descriptive name.
- **Group (`describe`) by lifecycle action** (index, show, store…), not arbitrarily.
- **Tag tests** (`#smoke`, `#slow`) to run subsets.

## Assertions
- **Assert a known literal, or compute it a different way.** If you compute the expected value with the implementation's own logic, the test passes when that logic is wrong.
- **A write test asserts the complete result**: response, persisted state, dispatched jobs or events, and sent mail or notifications. On failure paths, assert that none of these happened.
- **Select UI elements by role and accessible name** (or a dedicated `data-test`/`data-testid` attribute), never by tag or CSS class.
- **Prefer subject-specific assertions** (`assertNotFound`, "record exists in DB", format matchers) over a generic status or `toBe(true)`. Their failure messages name the problem.
- **Assert each fact once.** Don't check for a 200 before a content check that already implies it.
- **When a serialized shape is a contract**, assert the exact key set so any newly exposed field fails the test.
- **Keep large payloads in fixture files.**
- **Confirm an assertion or matcher exists** in the installed version before using it.

## Test data and isolation
- **Each test creates its own data**: only the records it needs, never shared global seeds, and never mutating another test's records.
- **Use factories with named states** ("unverified") instead of raw attribute values. Shared setup holds configuration only, never records.
- **Choose isolation in this order:**
  1. The framework's built-in fake
  2. An app-provided fake implementation
  3. A mock, only for things that leave the process or are nondeterministic
  4. The real thing
- **Never mock the ORM or query builder.** Use a real test database.
- **Mock only at system boundaries** (third-party APIs, time, randomness, sometimes the filesystem); never your own modules.
- **Give external services SDK-style interfaces** (`getUser(id)`, `createOrder(data)`) instead of one generic `fetch(endpoint, options)`, so each fake returns one shape with no conditional logic.
- **Scope fakes to specific classes and create them inside the test.** A catch-all fake can hide unexpected dispatches.
- **Create prerequisite records before faking events.** A global event fake can suppress lifecycle hooks, such as ID generation.
- **Control nondeterminism**: freeze time, fix random and ID generators when asserting them, fake `sleep`, and restore all of these afterwards.
- **Block all unmatched outbound HTTP globally** and fake exact endpoints per test. Also simulate timeouts, connection failures, and error statuses.
- **Assert reported exceptions with a reporter fake** rather than disabling exception handling, which changes the response under test.
- **Randomize ports** (port 0) for servers started in tests.
- **Run e2e tests in a production-like environment**, for example containers.

## Endpoint and security tests
- **Per endpoint, cover:**
  - missing or invalid authentication
  - wrong tenant
  - insufficient role
  - route or scope constraint violation
  - failed validation
  - the valid path (response plus persisted state)
- **Assert the real unauthenticated behavior**: APIs return 401, browser routes redirect to login.
- **Cross-tenant access should return 404, not 403.** A 403 confirms the resource exists.
- **Keep the full permission matrix in policy unit tests.** Endpoint tests need only one refused role, to prove authorization is wired in. Iterate unprivileged roles with parameterized cases.
- **Keep the value matrix in validator unit tests.** Endpoint tests need at least one invalid case, asserting the exact user-facing message.
- **Test escaping** of every user-provided free-text field that is rendered in HTML or email.
- **Test injection through dynamic identifiers** (sort column, direction, filter field names).
- **Test over-posting**: unexpected payload keys must not set protected attributes.

## Suite performance
- **Measure first.** Profile, find the 10 slowest tests, and fix their shared cause.
- **Make the test environment cheap**: lower the password-hash cost, disable debuggers, coverage, and APM unless needed.
- **Set global safety nets**: block stray HTTP, fake sleep so backoff doesn't wait, fake external error reporting.
- **Keep tests parallel-safe**: no order dependence, and no shared files, cache keys, or queues.
- **In CI**, use test-impact selection and timing-balanced sharding, and commit the timing file.
- **Pin the runtime version** across developers, CI, and production.

## Reviewing tests
- **When a test fails, classify the failure before editing anything**: the requirements changed (update the test), the implementation is wrong (fix the code), or the test is wrong (fix the test). Prefer fixing code; never edit a test just to make it pass.
- **For each test, name the defect it would catch.** A passing test can have zero value.
- **Checklist:**
  - Each test passes alone and in any order.
  - Time, randomness, sleep, and HTTP are controlled.
  - Fakes are scoped to specific classes.
  - Every write asserts its side effects.
- **Use coverage to find untested paths** (for example, catch blocks that never run).
- **Report findings; don't delete or rewrite tests without approval.** Report a suite-wide pattern once, not per file.
