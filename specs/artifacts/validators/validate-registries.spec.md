---
type: validator
category: artifacts
fidelity: process
criticality: IMPORTANT
failure_mode: Without automated registry validation, registries drift into backlogs, index and body fall out of sync, and required registries silently go missing from projects
governed-by:
  - specs/features/registry-specs.spec.md
  - specs/interfaces/formats/validator-output.spec.md
specifies:
  - scripts/validate-registries.sh
---

# Registry Validation Script

Validates `registries/` against the taxonomy and rules in `specs/features/registry-specs.spec.md`. Backs the `/livespec:audit validate` Registry Integrity check.

## Requirements

- [!] Verifies the three required registries exist
  - `decisions.md`, `debt.md`, `security.md` must be present (ERROR if missing)

- [!] Validates registry files only
  - `registries/proposals.md` and `registries/README.md` are not registries and raise no finding

- [!] Verifies each registry file's frontmatter
  - `store: registry`, `type` matching the filename, `schema_version`, `last_reviewed`, `entries` present
  - `last_reviewed` is a valid ISO date

- [!] Verifies entry integrity per file
  - Every ID uses the prefix matching its registry type (`DEC-`, `DEBT-`, `SEC-`, `CON-`, `GAP-`, `DEP-`, `ISSUE-`)
  - The frontmatter `entries` index matches the markdown body `## ID:` sections exactly (no orphans either direction)

- [!] For a project that has accepted 5.14.0 or later (`project.yaml` `livespec.version`), verifies entry IDs and status
  - An `- id:` value or `## ID` heading not matching `<PREFIX>-[0-9A-HJKMNP-TV-Z]{3,}` is an ERROR (`invalid-id`), never skipped or truncated
  - The same ID twice among one file's entries is an ERROR (`duplicate-id`)
  - A status other than `open` or `accepted`, or no status, is an ERROR (`invalid-status`)
  - A non-decision `accepted` entry without `accepted_reason` is an ERROR (`missing-accepted-reason`)
  - Entry order is not checked
  - A project with an earlier or no accepted version is checked exactly as before, including how IDs are read

- [!] Flags likely process violations as warnings (not errors)
  - Entry summaries that read like work items (leading verb: implement/fix/add/refactor/resolve/…) warn
  - A registry with `last_reviewed` older than 90 days (3 months) warns as stale

- [!] Exit code contract
  - Exit 0 when there are no errors (warnings allowed)
  - Exit 1 when any error is found

## Validation

- [ ] Missing required registry produces an ERROR and exit 1
- [ ] Index/body mismatch produces an ERROR naming the offending IDs
- [ ] Wrong ID prefix for the registry type produces an ERROR
- [ ] Stale registry (>90 days) produces a WARN, not an ERROR
- [ ] Clean registry set exits 0
- [ ] A `registries/proposals.md` produces no finding
- [ ] At 5.14.0: `DEBT-7KQ`, `DEBT-042` and `DEC-0A1` pass; `DEBT-7K`, `debt-7kq`, `SEC-AR-001`, `GAP-I0L` and `GAP-OU1` raise `invalid-id`
- [ ] At 5.14.0: a repeated ID raises `duplicate-id`
- [ ] At 5.14.0: each of `resolved`, `rejected`, `closed`, `done`, `superseded` and a missing status raises `invalid-status`
- [ ] At 5.14.0: `accepted` without `accepted_reason` raises `missing-accepted-reason`; with it, none; a decision without it, none
- [ ] An out-of-order registry raises no finding
- [ ] The same fixtures at an earlier accepted version, or with no `project.yaml`, raise none of these four rules
