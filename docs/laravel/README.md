# Laravel

Laravel's stack guidance comes from **Laravel Boost** when the project uses it: the `<laravel-boost-guidelines>` block in `AGENTS.md` and `CLAUDE.md`, the skills listed in `boost.json`, and its MCP server (version-matched docs, Artisan, database and log tools). Boost's guidance is the framework convention, so it ranks above the generic `docs/` (see *Precedence* in `.claude/rules/guardrails.md`).

- Read Boost's guidelines and skills before the generic `docs/` topics; use its MCP tools for docs and application state.
- Keep harness content outside Boost's generated blocks; `boost:update` regenerates them.
- Skills Boost owns (listed in `boost.json`) are Boost's; the harness doesn't install its own skill under the same name.
- `composer require`/`update` runs `boost:update`, which rewrites `AGENTS.md`: revert that change, or commit it on its own like a harness update, never inside a story's commit.
- Generators: `php artisan make:*` (see `php artisan list make`); the hook enforces the per-file ones.

Add a topic file here only for what Boost doesn't cover and a run showed was missing, with the Laravel version it was checked on.
