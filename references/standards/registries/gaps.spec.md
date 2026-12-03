---
type: registry
category: artifacts
fidelity: full-detail
criticality: IMPORTANT
failure_mode: Without a defined format, gap entries become vague wish lists rather than precise state observations of missing coverage
governed-by:
  - specs/features/registry-specs.spec.md
---

# Gap Registry Format

Defines the format for gap entries in `registries/gaps.md`. Gaps track known missing coverage — what should exist but doesn't yet. **Recommended registry.**

## Requirements

- [!] Each gap entry is a state observation, not a work item
  - Entry reads as: "X is missing because..."
  - NOT: "implement X" or "add X"
  - When a gap becomes actionable, a ticket reference may be added; the entry is removed when the gap is filled

- [!] Registry file uses YAML frontmatter with entries index

```yaml
---
store: registry
type: gaps
schema_version: 2
last_reviewed: YYYY-MM-DD
entries:
  - id: GAP-3MX
    summary: One-line description of missing coverage
    severity: high
    status: open
---
```

- [!] Markdown body provides detail per entry

```markdown
## GAP-3MX: Descriptive title

**Context**: Why this gap exists, what evidence surfaced it.
**Scope**: What area is affected by the missing coverage.
```

- [!] Entry fields are constrained
  - `severity`: critical, high, medium, low
  - `status`: `open` (a fix is expected) or `accepted` (no fix is planned; a person sets it, with a one-line `accepted_reason`); resolved entries are removed, not marked
  - `id`: `GAP-` plus three or more Crockford base-32 characters (`0-9A-HJKMNP-TV-Z`), generated at random, unique among live entries; existing all-digit IDs remain valid

## Validation

- [ ] Every entry reads as a state observation ("X is missing because...")
- [ ] No entry reads as a work item ("implement X", "add X")
- [ ] Frontmatter entries array matches markdown detail sections
- [ ] IDs are unique among live entries
- [ ] All required fields present (id, summary, severity, status), plus `accepted_reason` on an `accepted` entry
