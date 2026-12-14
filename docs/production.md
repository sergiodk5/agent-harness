# Going to production

## Observability
- **Monitor four layers**:
  - Uptime
  - User-facing and runtime metrics
  - Distributed tracing (OpenTelemetry)
  - Logs
- **Plan logging from day one.** Use structured JSON with context fields, so logs answer questions like error rate or where a request went.
- **Add a correlation/transaction ID** to every log line within a request, and propagate it across services.
- **Log to stdout.** The environment routes logs to their destination; the app never hard-codes one.
- **Consider an APM tool** for unknown unknowns (slow transactions, end-user latency).
- **Expose a secured maintenance endpoint** for diagnostics that is easier to get from code.

## Runtime
- **Delegate TLS, compression, static assets, and rate limiting** to a reverse proxy, CDN, or cloud edge.
- **Be stateless.** Sessions, cache, and uploads live in external stores; instances are disposable.
- **Let the platform guard uptime.** Use the orchestrator or systemd, not a custom process manager inside a managed platform, which hides failures.
- **Use all CPU cores** by running enough replicas or workers.
- **Measure and cap memory usage**, and alert on growth.
- **Shut down gracefully on SIGTERM**: stop accepting traffic, finish in-flight requests, close resources.

## Configuration
- **Read env vars only in the config layer**; app code reads typed, validated config with defaults, and invalid config fails at startup.
- **Never commit plaintext production secrets.** Use a secret manager or an encrypted env file injected at runtime.

## Delivery
- **Commit a lockfile** and install from it exactly in CI and production.
- **Use LTS runtime versions.**
- **Automated, atomic, zero-downtime deployments**, shipped frequently.
- **Scan dependencies for vulnerabilities continuously.**
- **Code with production in mind**:
  - Follow the [12-factor](https://12factor.net/) principles.
  - Cache heavily, but never fail on a cache miss.
  - Run the same code in tests as in production, with no `if (test)` branches.
