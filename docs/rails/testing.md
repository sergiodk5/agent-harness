# Rails: testing (RSpec)

Extends [../testing.md](../testing.md).

## Layout and structure
- **Mirror app paths**: `app/services/foo/bar.rb` → `spec/services/foo/bar_spec.rb`.
- **Prefer request specs** over controller specs for HTTP behavior.
- **Use `subject(:result) { described_class.new(**params).call }`** and override `let(:params)` per context, happy path first.
- **Extend existing `context` blocks** rather than duplicating setup. Put repeated auth and tenancy checks in `shared_examples`, and shared setup in `shared_context`.
- **Use `have_attributes(...)`** when one operation changes several attributes.

## Data and doubles
- **Use FactoryBot with traits**; build (`build`/`build_stubbed`) when persistence isn't needed.
- **Use `instance_double`/`class_double`** (verified doubles), defined in one top-level `before`; override only what differs per context.
- **Use `WebMock.disable_net_connect!(allow_localhost: true)`**, with VCR cassettes or explicit stubs for outbound HTTP.
- **Use `freeze_time`/`travel_to`** for time, and `be_within(1.second)` for timestamps.
- **Jobs:** use `have_enqueued_job` (ActiveJob) or Sidekiq's `fake!` + `drain` for enqueue assertions, and perform inline only where the test needs the side effect.

## What not to test
- **Don't test** factories, traits, Rails built-ins, framework configuration, or logging calls.
- **Use shoulda-matchers** for validations and associations instead of hand-written validity checks.
- **Test abstract base-class behavior once**, through the simplest concrete subclass.

## Config
- **In `spec_helper`/`rails_helper`, set:**
  - random order
  - `filter_run_when_matching :focus`
  - `example_status_persistence_file_path` (enables `--only-failures`)
  - `raise_errors_for_deprecations!`
- **Use transactional fixtures** by default. Switch to truncation only for tests that need real commits (after-commit callbacks, multiple threads).
