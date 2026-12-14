# Generators: the project's CLI creates files

- If the project has a CLI that generates files (e.g. `nest generate`, `php artisan make:*`, `bin/rails generate`, `typeorm migration:create`, `prisma migrate`, `manage.py makemigrations`), **every file it can generate is created with it**. Never write such a file by hand, not even one.
- Don't know what the CLI offers? Run its help first (`npx nest generate --help`, `php artisan list make`, `bin/rails generate --help`, …) and use it for everything it lists. The known generators are in `AGENTS.md` (Generators) and `.claude/hooks/generators.json`.
- Workflow: run the generator (non-interactive flags, the project's naming and paths), then edit the generated file. Prefer flags that match the project's conventions (e.g. `--no-spec`, `--flat`, `--test-framework`) over deleting output afterwards.
- The obligation is per file: use a generator when it creates the kind of file you need as a starting point you'd edit. Generators that emit a whole resource at once (scaffolds) are optional; don't use them to produce files you'd rewrite.
- Only create by hand what the CLI cannot generate, and say so in your report.
- This is enforced: a hook blocks creating generator-owned files by hand (Write, or shell redirects/`touch`/`cp`) and names the command to use. To register another generator, add it to `.claude/generators.json`.
