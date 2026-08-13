#!/usr/bin/env bash
#
# --- USAGE-START ---  (sentinel for usage(); do not remove)
# deploy-team.sh -- Deploy a NEXUS runbook's roster as a working team, in one command.
#
# strategy/runbooks.json defines each runbook's roster by agent SLUG (the .md
# filename stem). install.sh selects agents by a DIFFERENT identifier: the
# slugified `name:` frontmatter. For most of the corpus these disagree
# (engineering-frontend-developer vs frontend-developer), so a roster cannot be
# piped into `install.sh --agents-file` directly — unmatched entries install
# nothing, silently. This script resolves stems to install slugs via lib.sh's
# agent_slug() (the same function convert.sh and install.sh use) and fails loudly
# on anything that does not resolve.
#
# Usage:
#   ./scripts/deploy-team.sh <runbook-slug> [options] [-- <install.sh flags>]
#
# Options:
#   --group <a,b>     Only these roster groups (default: all). Case-insensitive.
#   --tool <a,b>      Passed through to install.sh (default: its own default)
#   --dry-run         Print the resolved roster and the install plan; write nothing
#   --list            List available runbooks and exit
#   --show            Print the resolved install slugs and exit (no install)
#   --help            Show this help
#
# Examples:
#   ./scripts/deploy-team.sh agentic-product-studio
#   ./scripts/deploy-team.sh agentic-product-studio --tool claude-code
#   ./scripts/deploy-team.sh agentic-product-studio --group "Command,Quality Gate"
#   ./scripts/deploy-team.sh startup-mvp --dry-run
#
# --- USAGE-END ---  (sentinel for usage(); do not remove)
# Platform support:
#   Linux, macOS (requires bash 3.2+), Windows Git Bash / WSL

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=lib.sh
. "$SCRIPT_DIR/lib.sh"
init_ansi

# lib.sh supplies colors, slugify and agent_slug; the reporting helpers below
# are local (install.sh keeps its own copies for the same reason).
err()    { printf "${C_RED}[ERR]${C_RESET} %s\n" "$*" >&2; }
header() { printf "\n${C_BOLD}%s${C_RESET}\n" "$*"; }
dim()    { printf "${C_DIM}%s${C_RESET}\n" "$*"; }

JSON="$REPO_ROOT/strategy/runbooks.json"

usage() {
  sed -n '/--- USAGE-START ---/,/--- USAGE-END ---/p' "${BASH_SOURCE[0]}" \
    | sed 's/^# \{0,1\}//; /--- USAGE-\(START\|END\) ---/d'
}

command -v python3 >/dev/null 2>&1 || {
  err "python3 is required to read $JSON"; exit 2
}
[[ -f "$JSON" ]] || { err "not found: $JSON"; exit 2; }

# ---------------------------------------------------------------------------
# Args
# ---------------------------------------------------------------------------
RUNBOOK=""
FILTER_GROUPS=""
DRY_RUN=false
SHOW_ONLY=false
PASSTHRU=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --group)   FILTER_GROUPS="${2:?'--group requires a value'}"; shift 2 ;;
    # Value-taking install.sh flags must consume their argument here, or it
    # falls through to the positional branch and is misread as the runbook name.
    --tool|--path|--jobs)
               PASSTHRU+=("$1" "${2:?"$1 requires a value"}"); shift 2 ;;
    # Selection is owned by the roster; these would fight it.
    --division|--agent|--agents-file)
               err "$1 is not supported here — deploy-team.sh selects agents from the runbook roster."
               err "use ./scripts/install.sh directly for manual selection."
               exit 1 ;;
    --dry-run) DRY_RUN=true; shift ;;
    --show)    SHOW_ONLY=true; shift ;;
    --list)
      printf "\nAvailable runbooks:\n\n"
      python3 - "$JSON" <<'PY'
import json, sys
for rb in json.load(open(sys.argv[1]))["runbooks"]:
    n = sum(len(g.get("agents", [])) for g in rb.get("roster", []))
    print(f'  {rb["slug"]:<26} {n:>3} agents  {rb.get("mode","")}')
    print(f'  {"":<26}          {rb.get("summary","")}\n')
PY
      exit 0 ;;
    --help|-h) usage; exit 0 ;;
    --)        shift; PASSTHRU+=("$@"); break ;;
    -*)        PASSTHRU+=("$1"); shift ;;
    *)
      [[ -n "$RUNBOOK" ]] && { err "unexpected argument: $1"; exit 1; }
      RUNBOOK="$1"; shift ;;
  esac
done

[[ -n "$RUNBOOK" ]] || { usage; exit 1; }

# ---------------------------------------------------------------------------
# 1. Pull the roster stems for this runbook (optionally filtered by group)
# ---------------------------------------------------------------------------
# 2>&1 so the python-side __ERR__ message lands in $STEMS for the handler below.
STEMS="$(python3 - "$JSON" "$RUNBOOK" "$FILTER_GROUPS" 2>&1 <<'PY'
import json, sys
data, want, groups = sys.argv[1], sys.argv[2], sys.argv[3]
runbooks = json.load(open(data))["runbooks"]
rb = next((r for r in runbooks if r.get("slug") == want), None)
if rb is None:
    sys.exit(f"__ERR__ unknown runbook '{want}'. "
             f"Known: {', '.join(r.get('slug','?') for r in runbooks)}")
wanted = [g.strip().lower() for g in groups.split(",") if g.strip()]
seen, out, matched = set(), [], []
for g in rb.get("roster", []):
    name = g.get("group", "")
    if wanted and name.strip().lower() not in wanted:
        continue
    matched.append(name)
    for slug in g.get("agents", []):
        if slug not in seen:
            seen.add(slug); out.append(slug)
if wanted and not matched:
    sys.exit(f"__ERR__ no roster group matched '{groups}'. "
             f"Groups: {', '.join(g.get('group','?') for g in rb.get('roster', []))}")
print("\n".join(out))
PY
)" || { err "${STEMS#__ERR__ }"; exit 1; }

[[ -n "$STEMS" ]] || { err "runbook '$RUNBOOK' resolved to an empty roster"; exit 1; }

# ---------------------------------------------------------------------------
# 2. Map stem -> agent file. Non-division dirs never hold installable agents.
# ---------------------------------------------------------------------------
cd "$REPO_ROOT"
STEM_MAP="$(git ls-files '*/*.md' | awk -F/ '
  $1 == "integrations" || $1 == "examples" || $1 == "strategy" || $1 == "scripts" { next }
  { path = $0; n = split(path, parts, "/"); stem = parts[n]; sub(/\.md$/, "", stem);
    print stem "\t" path }')"

# ---------------------------------------------------------------------------
# 3. Resolve each stem to the slug install.sh actually matches on
# ---------------------------------------------------------------------------
RESOLVED=""
UNRESOLVED=""
count=0
while IFS= read -r stem; do
  [[ -z "$stem" ]] && continue
  path="$(printf '%s\n' "$STEM_MAP" | awk -F'\t' -v s="$stem" '$1 == s { print $2; exit }')"
  if [[ -z "$path" ]]; then
    UNRESOLVED+="  $stem -- no agent file with that filename stem"$'\n'
    continue
  fi
  slug="$(agent_slug "$path")"
  if [[ -z "$slug" ]]; then
    UNRESOLVED+="  $stem -- $path has no 'name:' frontmatter"$'\n'
    continue
  fi
  RESOLVED+="$slug"$'\n'
  incr count
done <<< "$STEMS"

if [[ -n "$UNRESOLVED" ]]; then
  err "roster entries in '$RUNBOOK' did not resolve to installable agents:"
  printf '%s' "$UNRESOLVED" >&2
  err "run ./scripts/check-runbooks.sh to find the stale slugs"
  exit 1
fi

if $SHOW_ONLY; then
  printf '%s' "$RESOLVED"
  exit 0
fi

# ---------------------------------------------------------------------------
# 4. Hand the resolved set to install.sh
# ---------------------------------------------------------------------------
AGENTS_FILE="$(mktemp "${TMPDIR:-/tmp}/agency-team-XXXXXX")"
trap 'rm -f "$AGENTS_FILE"' EXIT
{
  echo "# Generated by scripts/deploy-team.sh from runbook '$RUNBOOK'"
  echo "# Do not edit -- regenerate instead."
  printf '%s' "$RESOLVED"
} > "$AGENTS_FILE"

header "Deploying team: $RUNBOOK"
dim "  $count agents${FILTER_GROUPS:+ (groups: $FILTER_GROUPS)}"

if $DRY_RUN; then
  printf '\n'
  printf '%s' "$RESOLVED" | sed 's/^/  /'
  printf '\n'
  PASSTHRU+=(--dry-run)
fi

# Not exec'd: the EXIT trap must still fire to remove the generated agents file.
"$SCRIPT_DIR/install.sh" --agents-file "$AGENTS_FILE" \
  ${PASSTHRU[@]+"${PASSTHRU[@]}"}
