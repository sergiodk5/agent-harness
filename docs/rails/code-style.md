# Rails: code style

Extends [../code-style.md](../code-style.md).

- **RuboCop (with `rubocop-rails`, `rubocop-rspec`, `rubocop-performance`) is the source of truth.** Run it on changed files after edits.
- **Every `rubocop:disable` carries its reason on the same line**, scoped as narrowly as possible. A bare disable is a finding.
- **Add `# frozen_string_literal: true`** at the top of every Ruby file if the project uses it (generators omit it).
- **Keep formatting-only changes out of logic commits.**
