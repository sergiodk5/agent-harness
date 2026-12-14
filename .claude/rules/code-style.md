# Code style

- The project's linter and formatter are the source of truth; don't hand-format against them.
- Names: descriptive and short; follow the language's casing conventions.
- Prefer immutable bindings, strict equality, and explicit types on public signatures.
- Name functions (including callbacks) where the language allows.
- Dependencies/imports at the top of the file.
- **Don't add comments.** Shape and name the code so it explains itself; code that needs a comment needs refactoring (rename, extract). Add one only if it is truly valuable to the codebase and its owners (a constraint the code can't express), and then in the fewest words. Docstrings and API doc comments (JSDoc, PHPDoc, YARD) are allowed where the project uses them, held to the same minimum: what a caller needs, nothing the signature already says. Never commented-out code, banners, change narration, spec/story/criterion ids (FR-5, US-002, AC3), or TODOs without an issue reference. Justify every lint suppression inline.
- Search for an existing implementation before creating a new one; when deleting or renaming, remove every reference.

Details: `docs/code-style.md`.
