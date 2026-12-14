# Rails: outbound HTTP

Extends [../http-clients.md](../http-clients.md).

- **Set `open_timeout` and `read_timeout`** (Net::HTTP, Faraday, HTTParty) on every client. The library defaults are far too long.
- **Wrap each integration in one client class** (base URL, auth, timeouts, response parsing) under `app/clients/` or the app's existing equivalent.
- **Retry transient failures with backoff** (`faraday-retry`, `retriable`), and only for idempotent requests.
- **Never make external calls inside an open DB transaction.** Locks are held for the network round trip, and a rollback can't undo the call.
- **Move calls that can take more than a few seconds into a job.**
- **Filter external responses before exposing them** through your API.
- **No `if Rails.env.production?` stubs in app code.** Stub in specs (WebMock/VCR) or inject a fake client.
