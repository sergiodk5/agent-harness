---
paths:
  - "**/*.test.*"
  - "**/*.spec.*"
  - "**/*_test.*"
  - "**/*_spec.*"
  - "**/*Test.*"
  - "test/**"
  - "tests/**"
  - "spec/**"
---

# Testing

- Add or update tests for behavior and logic changes; not for copy, styling, or layout-only changes.
- Test observable behavior through the real entry point first (feature/API tests); unit-test only framework-free logic.
- Cover every changed decision (branch, validation, calculation, authorization) and its important failure modes.
- **Test the code you wrote, not the code you use.** Before writing a test, ask: *would it fail if our code were wrong, or only if the language, framework, or a package were broken?* Only the first kind belongs here. Don't test language or runtime built-ins, framework features (routing, DI, lifecycle, the validation engine, ORM persistence), third-party packages and SDKs, infrastructure (database engine, queues, network failures), declarative configuration re-asserted as literals, or test scaffolding (factories, fixtures). Do test what the project decided on top of them: business rules, your validation rules and their boundaries, authorization, queries and mappings, error handling, and the observable effect of your configuration, through the app's interface. The same question sizes the suite: one test per path in your code, not per input the framework funnels into it, and each variant proven once, at the lowest level that owns it. Delete or replace generated placeholder tests, and don't assert the same thing twice.
- For new work, agree the seams (public interfaces under test) with the user first; build in vertical slices: one failing test → minimal code → next test.
- Mock only at system boundaries (external APIs, time, randomness), never your own modules.
- Name = result + condition (`returns 404 when order belongs to another tenant`). Arrange / Act / Assert, one action per test.
- Assert known literals, never values computed with the implementation's own logic. Write tests assert all side effects (state, jobs, mail); failure paths assert none happened.
- Each test creates its own data via factories/states; never mock the ORM; block unmatched outbound HTTP; control time and randomness.
- Report code defects you find before writing tests for them; don't delete or rewrite existing tests without approval.
- Run the narrowest tests covering the change first, then the broader suite (or ask the user to).

Details: `docs/testing.md`.
