#!/usr/bin/env bash
# Normalize a commit message file in place to the project's canonical format.
#
# Canonical subject form:   type(scope): subject
#   - type:     lowercase, one of feat|fix|docs|style|refactor|test|chore|ci|perf|build|revert
#   - scope:    optional, lowercase, in parens
#   - subject:  no trailing period, hard cap 72 chars (truncated with ellipsis)
#
# Recoverable deviations are rewritten in place. Irrecoverable formats
# (empty message, no parseable type) cause a non-zero exit.

set -euo pipefail

readonly SUBJECT_MAX=72
readonly VALID_TYPES_RE='^(feat|fix|docs|style|refactor|test|chore|ci|perf|build|revert)$'

# Aliases mapped to canonical types.
alias_for() {
    case "$1" in
        feature|features) echo feat ;;
        bug|bugfix|hotfix) echo fix ;;
        doc) echo docs ;;
        tests|testing) echo test ;;
        refact) echo refactor ;;
        performance) echo perf ;;
        ci/cd|cicd) echo ci ;;
        *) echo "$1" ;;
    esac
}

usage() {
    echo "usage: $(basename "$0") <commit-msg-file>" >&2
    exit 2
}

normalize_subject() {
    local subject="$1"

    # Strip leading/trailing whitespace.
    subject="${subject#"${subject%%[![:space:]]*}"}"
    subject="${subject%"${subject##*[![:space:]]}"}"

    if [[ -z "$subject" ]]; then
        echo "commit-msg: subject line is empty" >&2
        return 1
    fi

    # Skip pass-through lines (merge/revert/fixup commits, comments).
    case "$subject" in
        '#'*|Merge*|Revert*|fixup!*|squash!*) printf '%s' "$subject"; return 0 ;;
    esac

    # Match: type(scope)?[!]?[:\s]\s*description
    local re='^([A-Za-z][A-Za-z0-9/_-]*)(\(([^)]*)\))?(!)?[[:space:]]*[:\-][[:space:]]*(.*)$'
    local fallback_re='^([A-Za-z][A-Za-z0-9/_-]*)[[:space:]]+(.+)$'

    local raw_type="" raw_scope="" bang="" desc=""
    if [[ "$subject" =~ $re ]]; then
        raw_type="${BASH_REMATCH[1]}"
        raw_scope="${BASH_REMATCH[3]}"
        bang="${BASH_REMATCH[4]}"
        desc="${BASH_REMATCH[5]}"
    elif [[ "$subject" =~ $fallback_re ]]; then
        raw_type="${BASH_REMATCH[1]}"
        desc="${BASH_REMATCH[2]}"
    else
        echo "commit-msg: cannot parse type from subject: $subject" >&2
        return 1
    fi

    # Canonicalize type.
    local lower_type
    lower_type="$(printf '%s' "$raw_type" | tr '[:upper:]' '[:lower:]')"
    local commit_type
    commit_type="$(alias_for "$lower_type")"

    if ! [[ "$commit_type" =~ $VALID_TYPES_RE ]]; then
        echo "commit-msg: unknown type '${raw_type}'. expected one of: feat, fix, docs, style, refactor, test, chore, ci, perf, build, revert" >&2
        return 1
    fi

    # Canonicalize scope (lowercase, trim).
    local scope=""
    if [[ -n "$raw_scope" ]]; then
        scope="${raw_scope#"${raw_scope%%[![:space:]]*}"}"
        scope="${scope%"${scope##*[![:space:]]}"}"
        scope="$(printf '%s' "$scope" | tr '[:upper:]' '[:lower:]')"
    fi

    # Canonicalize description: trim, drop trailing period(s), unify whitespace.
    desc="${desc#"${desc%%[![:space:]]*}"}"
    desc="${desc%"${desc##*[![:space:]]}"}"
    while [[ "$desc" == *. ]]; do
        desc="${desc%.}"
    done
    desc="$(printf '%s' "$desc" | tr -s '[:space:]' ' ')"

    if [[ -z "$desc" ]]; then
        echo "commit-msg: description is empty" >&2
        return 1
    fi

    # Build prefix and enforce 72-char cap.
    local prefix
    if [[ -n "$scope" ]]; then
        prefix="${commit_type}(${scope})${bang}: "
    else
        prefix="${commit_type}${bang}: "
    fi

    local max_desc=$(( SUBJECT_MAX - ${#prefix} ))
    if (( max_desc < 1 )); then
        echo "commit-msg: prefix '${prefix}' alone exceeds ${SUBJECT_MAX} chars" >&2
        return 1
    fi
    if (( ${#desc} > max_desc )); then
        desc="${desc:0:max_desc-3}..."
    fi

    printf '%s%s' "$prefix" "$desc"
}

main() {
    [[ $# -ge 1 ]] || usage
    local file="$1"
    [[ -f "$file" ]] || { echo "commit-msg: file not found: $file" >&2; exit 1; }

    # Read the file and split into the first non-comment subject line and the rest.
    local first_idx=-1 i=0
    local -a lines=()
    while IFS= read -r line || [[ -n "$line" ]]; do
        lines+=("$line")
    done < "$file"

    for i in "${!lines[@]}"; do
        local stripped="${lines[$i]}"
        stripped="${stripped#"${stripped%%[![:space:]]*}"}"
        if [[ -z "$stripped" || "$stripped" == \#* ]]; then
            continue
        fi
        first_idx=$i
        break
    done

    if (( first_idx < 0 )); then
        echo "commit-msg: no subject line found" >&2
        exit 1
    fi

    local normalized
    normalized="$(normalize_subject "${lines[$first_idx]}")" || exit 1

    # Trim trailing whitespace on every line; drop trailing blank lines.
    local -a out=()
    for i in "${!lines[@]}"; do
        local v="${lines[$i]}"
        v="${v%"${v##*[![:space:]$'\r']}"}"
        if (( i == first_idx )); then
            out+=("$normalized")
        else
            out+=("$v")
        fi
    done
    while (( ${#out[@]} > 0 )); do
        local last_idx=$(( ${#out[@]} - 1 ))
        if [[ -z "${out[$last_idx]}" ]]; then
            unset 'out[last_idx]'
        else
            break
        fi
    done

    # Write back: one line per element, terminated with newline.
    {
        for line in "${out[@]}"; do
            printf '%s\n' "$line"
        done
    } > "$file"
}

main "$@"
