# ADR format

ADRs live in `docs/adr/`, numbered sequentially: `0001-slug.md`, `0002-slug.md`. Scan for the highest existing number and add one.

## Template

```markdown
# <Short title of the decision>

<1–3 sentences: the context, what was decided, and why.>
```

That's usually all. The value is recording *that* a decision was made and *why*, not filling in sections.

## Optional sections (only when they add real value)
- **Status**: `proposed | accepted | deprecated | superseded by ADR-NNNN`, when decisions get revisited.
- **Considered options**: only when the rejected alternatives are worth remembering.
- **Consequences**: only for non-obvious downstream effects.

## What qualifies
- **Architectural shape**: "The write model is event-sourced; reads are projected into Postgres."
- **Integration patterns between contexts**: "Ordering and Billing communicate via events, not synchronous HTTP."
- **Technology choices with lock-in**: database, message bus, auth provider, deployment target. Not every library, only ones that would take months to swap.
- **Ownership and scope decisions**: "Customer data is owned by the Customer context; others reference it by ID only." The explicit no's matter as much as the yes's.
- **Deliberate deviations from the obvious path**: "Raw SQL instead of the ORM here because X." These stop the next engineer from "fixing" something deliberate.
- **Constraints invisible in the code**: compliance rules, partner SLAs, latency budgets.
- **Non-obvious rejections**: if GraphQL was considered and REST chosen for subtle reasons, record it before someone suggests GraphQL again.
