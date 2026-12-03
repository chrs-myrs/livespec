#!/usr/bin/env bash
# validate-registries.sh — Check registries/ against registry-specs.spec.md
#
# Usage: bash scripts/validate-registries.sh [--verbose] [--json]
#   --json  machine-readable output (specs/interfaces/formats/validator-output.spec.md)
# Exit 0: all checks pass (warnings allowed)
# Exit 1: one or more errors
#
# Specifies: specs/artifacts/validators/validate-registries.spec.md
# Governs:   specs/features/registry-specs.spec.md

set -uo pipefail

VERBOSE=""
JSON=false
for arg in "$@"; do
    case "$arg" in
        --verbose) VERBOSE="--verbose" ;;
        --json)    JSON=true ;;
        *)         echo "Usage: $0 [--verbose] [--json]" >&2; exit 2 ;;
    esac
done

if $JSON; then
    VO_HELPER="$(dirname "${BASH_SOURCE[0]}")/validator-output.sh"
    [[ -f "$VO_HELPER" ]] || { echo "ERROR: --json needs $VO_HELPER" >&2; exit 2; }
    # shellcheck source=validator-output.sh
    source "$VO_HELPER"
    vo_init validate-registries
fi

ERRORS=0
WARNINGS=0

REG_DIR="registries"
REQUIRED_TYPES="decisions debt security"
STALE_DAYS=90   # 3 months

# type -> expected ID prefix
prefix_for() {
    case "$1" in
        decisions) echo "DEC" ;;
        debt) echo "DEBT" ;;
        security) echo "SEC" ;;
        conflicts) echo "CON" ;;
        gaps) echo "GAP" ;;
        dependencies) echo "DEP" ;;
        issues) echo "ISSUE" ;;
        *) echo "" ;;
    esac
}

# ID, uniqueness and status rules bind a project once its accepted version
# (project.yaml livespec.version) reaches this release; earlier or absent
# versions are checked as before (registry-specs.spec.md).
GATE_VERSION="5.14.0"
# Letters spelled out: bracket ranges follow the locale in some shells and tools.
UPPER='ABCDEFGHIJKLMNOPQRSTUVWXYZ'
CROCKFORD='0123456789ABCDEFGHJKMNPQRSTVWXYZ'
ID_RE="^[$UPPER]+-[$CROCKFORD]{3,}\$"

# Accepted version from project.yaml's livespec block; empty when absent.
accepted_version() {
    [[ -f project.yaml ]] || return 0
    awk '/^livespec:/ {f=1; next}
         f && /^[^[:space:]#]/ {f=0}
         f && /^[[:space:]]+version:/ {sub(/^[[:space:]]+version:[[:space:]]*/, ""); sub(/[[:space:]]*#.*/, "");
                                     gsub(/["'"'"']/, ""); print; exit}' project.yaml
}

# True when dotted version $1 >= $2; anything unparsable counts as lower.
version_ge() {
    [[ "$1" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+) ]] || return 1
    local a=("${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}") i
    [[ "$2" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+) ]] || return 1
    local b=("${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}")
    for i in 0 1 2; do
        (( 10#${a[i]} > 10#${b[i]} )) && return 0
        (( 10#${a[i]} < 10#${b[i]} )) && return 1
    done
    return 0
}

GATED=false
version_ge "$(accepted_version)" "$GATE_VERSION" && GATED=true

# Work-item verbs that signal a ticket, not a state observation
WORKITEM_RE='^(implement|fix|add|refactor|resolve|try|migrate|patch|create|build|update|remove) '

# error|warn <rule> <path> <subject> <message>: rule codes are part of the output contract
error() { echo "  ERROR: $4"; ((ERRORS++)); $JSON && vo_finding error "$1" "$2" "$3" "$4"; }
warn()  { echo "  WARN:  $4"; ((WARNINGS++)); $JSON && vo_finding warning "$1" "$2" "$3" "$4"; }
# One text line listing every id, one finding per id.
error_each() {
    local id
    echo "  ERROR: $4"; ((ERRORS++))
    $JSON || return 0
    for id in $3; do vo_finding error "$1" "$2" "$id" "$4"; done
}
ok()    { [[ "$VERBOSE" == "--verbose" ]] && echo "  OK:    $1"; return 0; }

if [[ ! -d "$REG_DIR" ]]; then
    echo "ERROR: no $REG_DIR/ directory — run /livespec:init or create required registries"
    $JSON && vo_finding error missing-registry-dir "$REG_DIR" "" "no $REG_DIR/ directory"
    exit 1
fi

echo "Registry validation ($REG_DIR/):"
echo

# --- Required registries exist ---
for t in $REQUIRED_TYPES; do
    if [[ -f "$REG_DIR/$t.md" ]]; then
        ok "required registry present: $t.md"
    else
        error missing-registry "$REG_DIR/$t.md" "" "required registry missing: $REG_DIR/$t.md"
    fi
done

# --- Per-file checks ---
today_days=$(( $(date +%s) / 86400 ))

# Days since 1970-01-01 for a YYYY-MM-DD date that exists; fails otherwise.
# Arithmetic, because GNU date parses with -d and BSD date (macOS) with -j,
# and BSD silently rolls 02-30 over into March.
iso_days() {
    [[ "$1" =~ ^([0-9]{4})-([0-9]{2})-([0-9]{2})$ ]] || return 1
    local y=$((10#${BASH_REMATCH[1]})) m=$((10#${BASH_REMATCH[2]})) d=$((10#${BASH_REMATCH[3]}))
    local mdays=(31 28 31 30 31 30 31 31 30 31 30 31)
    (( y % 4 == 0 && (y % 100 != 0 || y % 400 == 0) )) && mdays[1]=29
    (( m >= 1 && m <= 12 && d >= 1 && d <= mdays[m-1] )) || return 1
    (( m <= 2 )) && y=$((y - 1))
    local era=$((y / 400)) yoe doy
    yoe=$((y - era * 400))
    doy=$(( (153 * (m > 2 ? m - 3 : m + 9) + 2) / 5 + d - 1 ))
    echo $(( era * 146097 + yoe * 365 + yoe / 4 - yoe / 100 + doy - 719468 ))
}

for f in "$REG_DIR"/*.md; do
    base=$(basename "$f")
    # Neither is a registry: proposals.md stages proposals from outside the
    # project, outside the record (registry-specs.spec.md).
    [[ "$base" == "README.md" || "$base" == "proposals.md" ]] && continue
    type="${base%.md}"
    expected_prefix=$(prefix_for "$type")

    if [[ -z "$expected_prefix" ]]; then
        warn unknown-registry-type "$f" "" "$base: unknown registry type '$type' (not in taxonomy)"
        continue
    fi

    # Frontmatter block = lines between first and second '---'
    fm=$(awk 'NR==1&&$0=="---"{f=1;next} f&&$0=="---"{exit} f{print}' "$f")
    # Everything after the SECOND '---'; stays on across body horizontal rules
    body=$(awk 'b{print} $0=="---"{c++; if(c==2)b=1}' "$f")

    # Frontmatter required keys
    grep -q '^store: *registry' <<<"$fm" || error missing-key "$f" store "$base: missing 'store: registry'"
    grep -qE "^type: *${type}([^A-Za-z0-9_]|\$)" <<<"$fm" || error type-mismatch "$f" "" "$base: 'type' does not match filename ($type)"
    grep -q '^schema_version:' <<<"$fm" || error missing-key "$f" schema_version "$base: missing 'schema_version'"
    grep -q '^entries:' <<<"$fm" || error missing-key "$f" entries "$base: missing 'entries' key"

    # Staleness from last_reviewed
    lr=$(grep -m1 '^last_reviewed:' <<<"$fm" | sed 's/last_reviewed: *//' | tr -d ' ')
    if [[ -z "$lr" ]]; then
        error missing-key "$f" last_reviewed "$base: missing 'last_reviewed'"
    else
        if ! lr_days=$(iso_days "$lr"); then
            error invalid-date "$f" last_reviewed "$base: last_reviewed '$lr' is not a valid ISO date"
        else
            age_days=$(( today_days - lr_days ))
            (( age_days > STALE_DAYS )) && warn stale "$f" "" "$base: stale — last_reviewed $lr ($age_days days ago, >${STALE_DAYS}d)"
        fi
    fi

    if $GATED; then
        # Whole tokens, so a malformed ID is reported rather than skipped or truncated
        all_fm_ids=$(grep -E '^[[:space:]]*- id:' <<<"$fm" | sed -E 's/^[[:space:]]*- id:[[:space:]]*//; s/[[:space:]#].*//; s/["'"'"']//g' | LC_ALL=C sort)
        # Section headings of the form '## TOKEN: title' whose token holds a hyphen
        all_body_ids=$(grep -E '^## *[^ :]+-[^ :]*:' <<<"$body" | sed -E 's/^## *//; s/:.*//' | LC_ALL=C sort)

        while read -r id; do
            [[ -z "$id" ]] && continue
            [[ "$id" =~ $ID_RE ]] || error invalid-id "$f" "$id" \
                "$base: entry id '$id' is not a prefix plus three or more Crockford base-32 characters"
        done < <(printf '%s\n%s\n' "$all_fm_ids" "$all_body_ids" | LC_ALL=C sort -u)

        dups=$( { uniq -d <<<"$all_fm_ids"; uniq -d <<<"$all_body_ids"; } | grep -v '^$' | LC_ALL=C sort -u || true)
        [[ -n "$dups" ]] && error_each duplicate-id "$f" "$dups" \
            "$base: entry ids used more than once: $(echo $dups)"

        fm_ids=$(LC_ALL=C sort -u <<<"$all_fm_ids")
        body_ids=$(LC_ALL=C sort -u <<<"$all_body_ids")

        # Status and accepted_reason per index entry
        while IFS=$'\t' read -r id status reason; do
            [[ -z "$id" ]] && continue
            case "$status" in
                open) ;;
                accepted)
                    [[ "$type" != "decisions" && -z "$reason" ]] && error missing-accepted-reason "$f" "$id" \
                        "$base: entry '$id' is accepted without an accepted_reason" ;;
                "") error invalid-status "$f" "$id" "$base: entry '$id' has no status (open or accepted)" ;;
                *)  error invalid-status "$f" "$id" "$base: entry '$id' has status '$status' (open or accepted only)" ;;
            esac
        done < <(awk 'function flush() { if (id != "") print id "\t" st "\t" rs }
                      function val(s) { sub(/^[^:]*:[[:space:]]*/, "", s); sub(/[[:space:]]+#.*/, "", s);
                                        gsub(/["'"'"']/, "", s); sub(/[[:space:]]+$/, "", s); return s }
                      /^[[:space:]]*- id:/ { flush(); id = val($0); sub(/[[:space:]].*/, "", id); st = ""; rs = ""; next }
                      /^[^[:space:]]/ { flush(); id = ""; next }
                      id != "" && /^[[:space:]]+status:/ { st = val($0); next }
                      id != "" && /^[[:space:]]+accepted_reason:/ { rs = val($0); next }
                      END { flush() }' <<<"$fm")
    else
        # Entry IDs from frontmatter index
        fm_ids=$(grep -oE '^[[:space:]]*- id: *[A-Z]+-[0-9]+' <<<"$fm" | sed -E 's/.*id: *//' | sort)
        # Section IDs from body ('## PREFIX-NNN: ...')
        body_ids=$(grep -oE '^## *[A-Z]+-[0-9]+' <<<"$body" | sed -E 's/^## *//' | sort)
    fi

    # Prefix correctness (frontmatter)
    while read -r id; do
        [[ -z "$id" ]] && continue
        $GATED && ! [[ "$id" =~ $ID_RE ]] && continue   # already reported as invalid-id
        [[ "$id" == "$expected_prefix"-* ]] || error wrong-prefix "$f" "$id" "$base: entry '$id' has wrong prefix (expected $expected_prefix-)"
    done <<<"$fm_ids"

    # Index <-> body sync
    if [[ "$fm_ids" != "$body_ids" ]]; then
        # Gated lists are sorted bytewise, so compare them bytewise too
        cmp_locale=""; $GATED && cmp_locale="C"
        only_fm=$(LC_ALL=${cmp_locale:-${LC_ALL:-}} comm -23 <(echo "$fm_ids") <(echo "$body_ids") | grep -v '^$' || true)
        only_body=$(LC_ALL=${cmp_locale:-${LC_ALL:-}} comm -13 <(echo "$fm_ids") <(echo "$body_ids") | grep -v '^$' || true)
        [[ -n "$only_fm" ]] && error_each index-without-body "$f" "$only_fm" \
            "$base: entries in index without a body section: $(echo $only_fm)"
        [[ -n "$only_body" ]] && error_each body-without-index "$f" "$only_body" \
            "$base: body sections without an index entry: $(echo $only_body)"
    else
        n=$(grep -c '[A-Z]' <<<"$fm_ids"); [[ -z "$fm_ids" ]] && n=0
        ok "$base: index matches body ($n entries)"
    fi

    # Work-item language in summaries
    while IFS=$'\t' read -r id summary; do
        [[ -z "$summary" ]] && continue
        low=$(tr '[:upper:]' '[:lower:]' <<<"$summary")
        if grep -qE "$WORKITEM_RE" <<<"$low"; then
            warn work-item-summary "$f" "$id" "$base: summary reads like a work item, not a state observation: \"$summary\""
        fi
    done < <(awk '/^[[:space:]]*- id:/ {sub(/.*id:[[:space:]]*/, ""); id=$0; next}
                  /^[[:space:]]*summary:/ {sub(/^[[:space:]]*summary:[[:space:]]*/, ""); print id "\t" $0}' <<<"$fm")
done

echo
echo "Registry validation: $ERRORS error(s), $WARNINGS warning(s)"
(( ERRORS > 0 )) && exit 1
exit 0
