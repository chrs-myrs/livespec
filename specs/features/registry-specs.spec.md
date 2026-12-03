---
type: behavior
category: features
fidelity: behavioral
criticality: IMPORTANT
failure_mode: Without registry purpose alignment and a defined taxonomy, registries become backlogs or bug trackers rather than recording accepted current state, and projects get no registries at bootstrap so known tensions have nowhere to live
governed-by:
  - specs/foundation/constraints.spec.md
satisfies:
  - specs/foundation/outcomes.spec.md (Requirement 4: Sustainable methodology)
guided-by:
  - specs/strategy/ai-discoverability.spec.md
  - specs/workspace/patterns.spec.md
specifies:
  - references/standards/registries/decisions.spec.md
  - references/standards/registries/debt.spec.md
  - references/standards/registries/security.spec.md
  - references/standards/registries/conflicts.spec.md
  - references/standards/registries/gaps.spec.md
  - references/standards/registries/dependencies.spec.md
  - references/standards/registries/issues.spec.md
  - registries/proposals.md
supports:
  - specs/artifacts/validators/validate-registries.spec.md
---

# Registry Management

## Requirements

### Registries Track Accepted Current State

- [!] Registries record what is known to be true now — not desired state (specs) or actionable work (tickets)
  - Each entry is a state observation: "X was decided because...", "Y debt is accepted because...", "Z is missing because..."
  - If an entry reads like a work item ("implement X", "fix Y"), it belongs in a ticket, not a registry
  - An entry stays while the state it records is true; a ticket reference may be added to it and does not remove it
  - The change that makes an entry no longer true removes it: a partial fix narrows the entry to what remains, a permanent fix removes it whatever its status
  - The change that removes an entry, or moves it to `accepted`, names it, with what resolved it or where responsibility now lives
  - Git history is the archive — no Completed sections, no resolved entries retained

### Registry Taxonomy (Tiered)

- [!] Every project has three required registries
  - `registries/decisions.md` (`DEC-`) — architecture and design decisions with rationale and rejected alternatives
  - `registries/debt.md` (`DEBT-`) — accepted technical/spec debt with priority and timeline
  - `registries/security.md` (`SEC-`) — security considerations with severity and remediation status
  - Required because every project makes decisions, accrues some debt, and has a security posture. An empty registry is a valid state — it asserts "nothing accepted here yet", not "not tracked".

- [!] Two registries are recommended, created when project complexity warrants
  - `registries/conflicts.md` (`CON-`) — known contradictions between code, specs, and conventions with resolution status
  - `registries/gaps.md` (`GAP-`) — known missing specs, tests, or coverage with triage status
  - Recommended because both directly serve a review agent's core function: suppressing known issues and adjusting expectations for areas lacking coverage.

- [!] Two registries are optional, added only when the criterion is met
  - `registries/dependencies.md` (`DEP-`) — temporal risk state of external dependencies (sunset dates, migration status, version drift)
    - Criterion: the project has external dependencies with temporal risk that no package manager or tooling already tracks. Records temporal state only — dependency contract details belong in specs.
  - `registries/issues.md` (`ISSUE-`) — known problems accepted for now (what's broken but tolerated)
    - Criterion: the project has **no external ticketing platform**. Where a tracker exists (e.g. Jira), tolerated problems are tracked as tickets and `issues.md` is not created.

- [!] `registries/proposals.md`, where present, stages proposals from outside the project and is not part of the record
  - Written by other tools (an agreed AMP proposal, a residue harvest); each entry is someone else's reading the project has not verified
  - Entries carry no registry ID and no status; a session promotes an entry into a registry or a ticket, or drops it, and removes it from the file either way
  - It is not a registry: registry validation and the review agent leave it alone

### Registry Frontmatter Schema (v2)

- [!] All registry files use YAML frontmatter with a machine-readable entries index
  - `store: registry` — identifies the file as a registry
  - `type` — classifies the registry (decisions, debt, security, conflicts, gaps, dependencies, issues)
  - `schema_version: 2` — format version
  - `last_reviewed` — ISO date of the last full review: a deliberate pass over every entry that re-tests each `accepted_reason`
  - `entries` — array of entry summaries (machine-readable index)
  - Markdown body contains full detail per entry

### Entry Structure

- [!] All entries carry common structured metadata in the frontmatter entries array
  - Required common fields: `id`, `summary`, `severity` (critical/high/medium/low, or `n/a` where severity does not apply), `status`
  - `status` is `open` (a fix is expected) or `accepted` (no fix is planned); no other value is valid
    - Only a person sets `accepted`, and an accepted entry carries a one-line `accepted_reason`
    - Decisions are always `accepted` and carry no `accepted_reason`: the body holds the reasoning
  - An entry ID is the registry's prefix (`DEC-`, `DEBT-`, `SEC-`, `CON-`, `GAP-`, `DEP-`, `ISSUE-`) followed by three or more Crockford base-32 characters (`0-9A-HJKMNP-TV-Z`)
    - Writers generate three random characters, so parallel branches do not collide; where the registry file's git history is available they avoid IDs found there (advisory, never validated)
    - An ID is unique among the file's live entries
    - Existing all-digit IDs of three or more digits remain valid; nothing is migrated
  - Writers insert a new entry in byte-wise ID order in both the `entries` index and the body, never at the end; where a file is already out of order, before the first entry with a higher ID
  - Markdown body provides full detail per entry (context, evidence, scope, remediation, cross-references)

- [!] Type-specific fields extend the common set where the type requires them
  - decisions: `date`, `alternatives_considered` (frontmatter); rejected-alternatives rationale (body)
  - debt: `target` (resolution timeline, optional); effort/impact (body)
  - security: `regulatory_context` (optional — FCA rule, OWASP category, or compliance requirement; not baked into generic projects)
  - conflicts: `conflicting_sources` (file paths, frontmatter)
  - dependencies: sunset date / migration status / version-drift risk (body)
  - Type-specific fields are defined per registry in `references/standards/registries/<type>.spec.md`

- [!] The ID, uniqueness and status rules bind a project once it accepts them
  - They apply when `project.yaml` `livespec.version` is 5.14.0 or later
  - A project with an earlier or no accepted version is validated as before

### Review Agent Consumption

- Registries are structured for agent consumption, not just human record
  - An agent loads registry frontmatter (the lightweight index) at review start
  - For each finding it would raise, it checks whether a registry entry with matching context exists; if so it suppresses the finding or notes "known, see {ID}"; if not it raises it
  - Full detail sections are fetched by ID only when relevant to the work in hand
  - A citation to an ID no longer in the registry suppresses nothing; the finding stands on its own merits

### Resolution Process

- When an entry stops being true (decision reversed, debt paid, gap filled, issue fixed):
  1. Remove the entry from the frontmatter entries array
  2. Remove the corresponding markdown detail section
  3. Name the entry, and what resolved it, in the change that resolves it

### Registry Hygiene

- Entries must not be vague — each requires specific evidence and context
- `last_reviewed` moves only on a full review; adding or removing an entry is not a review
- A registry not reviewed for 3+ months is flagged as stale

## Validation

- [ ] Three required registries exist (decisions, debt, security)
- [ ] Recommended/optional registries present only when warranted, with correct type and ID prefix
- [ ] No registry entry reads like a work item ("implement X", "fix Y")
- [ ] Entries array in frontmatter matches markdown detail sections
- [ ] Entry IDs match the prefix and Crockford pattern and are unique among live entries
- [ ] Every status is `open` or `accepted`; every non-decision `accepted` entry has an `accepted_reason`
- [ ] A project that has not accepted 5.14.0 receives none of these findings
- [ ] No Completed sections or resolved entries retained in registry files
- [ ] No registry unreviewed for 3+ months without a staleness flag
- [ ] `registries/proposals.md` raises no registry finding
