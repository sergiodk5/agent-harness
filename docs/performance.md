# Performance

- **Keep request paths free of CPU-heavy work.** Offload it to workers, queues, or a better-suited service.
- **Prefer the standard library over utility dependencies** when it does the job: fewer dependencies and usually faster.
- **Offload static assets, compression, and TLS** to infrastructure built for them.
- **Cache aggressively**, but treat the cache as an optimization, never a source of truth.
- **Measure before optimizing**: profiling, APM, and memory tracking.
