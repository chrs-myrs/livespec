---
store: registry
type: issues
schema_version: 2
last_reviewed: 2026-07-06
entries:
  - id: ISSUE-001
    summary: init full setup offers an Operations domain the taxonomy does not have
    severity: low
    status: open
  - id: ISSUE-002
    summary: Workspace constitution and taxonomy templates carry retired paths and fail frontmatter validation
    severity: low
    status: open
  - id: ISSUE-003
    summary: AGENTS.md and its governing workspace specs disagree on frontmatter, edit warning and inlining
    severity: low
    status: open
---

# Issue Registry

Tracks known problems accepted for now — what's broken but tolerated.

---


## ISSUE-001: init full setup offers an Operations domain the taxonomy does not have

**Severity**: low
**Status**: open
**Recorded**: 2026-10-26 by gj1f8b at `222ee61`

Full setup mode in skills/init/SKILL.md asks for the project domain and offers Software, Governance, Operations and Hybrid. Operations is not in the taxonomy domain enum (software, generation, planning, documentation, governance, hybrid) and templates/workspace has no taxonomy-operations template, so choosing it writes a domain nothing else recognises. Generation, planning and documentation, which do exist, are not offered. Noticed in session gj1f8b while rewriting init; full mode was not exercised there.

## ISSUE-002: Workspace constitution and taxonomy templates carry retired paths and fail frontmatter validation

**Severity**: low
**Status**: open
**Recorded**: 2026-10-26 by gj1f8b at `222ee61`

templates/workspace/constitution-{light,moderate,aggressive}.md.template and taxonomy-*.spec.md.template declare governed-by paths under .livespec/standard/metaspecs/, a layout retired in v5, and lack type, category and fidelity, so a spec created from them fails validate-frontmatter.sh. specs/features/templates.spec.md lists them as the workspace bootstrap templates, but no skill references them: init and birth write their constitution and taxonomy inline. Session gj1f8b removed only their context_compression key. Either they are brought to the frontmatter init now writes, or they are retired and templates.spec.md updated.

## ISSUE-003: AGENTS.md and its governing workspace specs disagree on frontmatter, edit warning and inlining

**Severity**: low
**Status**: open
**Recorded**: 2026-10-26 by gj1f8b at `222ee61`

The regeneration in session gj1f8b (da9f5d2) found four places where AGENTS.md and the workspace specs governing it disagree. patterns.spec.md says AGENTS.md references workspace-agent.spec.md in frontmatter, but AGENTS.md has none. agents-md.spec.md calls for an HTML-comment edit warning, while agents/context-builder.md and every generated file use a blockquote. workspace-agent.spec.md asks for the spec-first template inlined in full, but LiveSpec's 40KB root only fits it compressed. The builder's content rule forbids references to specs/workspace/*.spec.md, yet AGENTS.md keeps four (taxonomy twice, workflows, folder-organization), because the inlined template and the taxonomy route readers there. Each needs the spec or the output brought into line.
