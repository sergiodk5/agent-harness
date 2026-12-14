---
paths:
  - "**/*.tsx"
  - "**/*.jsx"
  - "**/*.vue"
  - "**/*.svelte"
  - "**/*.css"
  - "**/*.scss"
  - "resources/js/**"
  - "resources/views/**"
  - "app/javascript/**"
  - "app/views/**"
---

# Frontend

- Use design-system components and tokens; no hand-rolled controls or hard-coded spacing/colors when a token exists.
- Key lists by stable identity, never index on reorderable/filterable lists.
- Revalidate state after `await` before writing to stores/route; drop stale responses.
- All user-facing text through i18n; placeholders match exactly.
- Accessibility: icon-only controls have accessible names; buttons have explicit `type`; keyboard reachable.
- No raw-HTML rendering of user/AI content without a sanitizer; only `http(s)` user URLs.

Details: `docs/frontend.md`.
