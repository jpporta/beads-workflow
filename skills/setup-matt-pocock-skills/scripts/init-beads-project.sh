#!/usr/bin/env bash
# Set up a repository for the beads workflow:
#   - a local beads database (bd init, without bd's own AGENTS.md/Cursor/Codex files)
#   - the Claude Code SessionStart hook that runs `bd prime`
#   - docs/agents/issue-tracker.md and docs/agents/domain.md
#   - an "## Agent skills" block in AGENTS.md (or CLAUDE.md)
#
# Usage: init-beads-project.sh [-p PREFIX] [-f] [DIR]
#   DIR      repository to set up (default: current directory)
#   -p       issue id prefix (default: bd's, the directory name)
#   -f       overwrite existing docs/agents/*.md
#
# Safe to rerun: every step skips what is already in place.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
templates="$(dirname "$here")"

prefix=""
force=0
while getopts "p:fh" opt; do
  case "$opt" in
    p) prefix="$OPTARG" ;;
    f) force=1 ;;
    h) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) exit 2 ;;
  esac
done
shift $((OPTIND - 1))
dir="${1:-.}"

say() { printf '==> %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

command -v bd >/dev/null || die "bd is not installed (brew install beads, or see https://github.com/gastownhall/beads)"
command -v git >/dev/null || die "git is not installed"
command -v jq >/dev/null || die "jq is not installed (brew install jq)"

mkdir -p "$dir"
cd "$dir"

# --- git ---------------------------------------------------------------------
if ! git rev-parse --git-dir >/dev/null 2>&1; then
  say "No git repository here; running git init"
  git init -q
fi
cd "$(git rev-parse --show-toplevel)"
root="$(pwd)"

# --- beads database ----------------------------------------------------------
if [ -d .beads ]; then
  say "Beads database already present"
else
  # bd init commits its files, together with anything already staged.
  if git rev-parse --verify -q HEAD >/dev/null && ! git diff --cached --quiet; then
    die "the git index has staged changes; bd init would commit them. Commit or unstage them, then rerun."
  fi
  hooks_before="$(git config --get core.hooksPath || true)"
  say "Initialising beads (bd init)"
  args=(--non-interactive --init-if-missing --skip-agents --quiet)
  [ -n "$prefix" ] && args+=(-p "$prefix")
  bd init "${args[@]}"
  hooks_after="$(git config --get core.hooksPath || true)"
  if [ -n "$hooks_before" ] && [ "$hooks_before" != "$hooks_after" ]; then
    warn "bd init changed core.hooksPath from '$hooks_before' to '$hooks_after'. Move your hooks or restore it: git config core.hooksPath '$hooks_before'"
  fi
fi

# --- Claude Code SessionStart hook -------------------------------------------
settings=.claude/settings.json
mkdir -p .claude
[ -f "$settings" ] || echo '{}' >"$settings"
if jq -e '[.hooks.SessionStart[]?.hooks[]?.command] | any(startswith("bd prime"))' "$settings" >/dev/null; then
  say "bd prime hook already in $settings"
else
  say "Adding the bd prime SessionStart hook to $settings"
  tmp="$(mktemp)"
  jq '.hooks.SessionStart += [{"matcher": "", "hooks": [{"type": "command", "command": "bd prime --hook-json"}]}]' "$settings" >"$tmp"
  mv -f "$tmp" "$settings"
fi

# --- docs/agents --------------------------------------------------------------
mkdir -p docs/agents
copy_doc() { # template target
  if [ -f "$2" ] && [ "$force" -eq 0 ]; then
    say "$2 exists; leaving it (use -f to overwrite)"
  else
    cp -f "$1" "$2"
    say "Wrote $2"
  fi
}
copy_doc "$templates/issue-tracker-beads.md" docs/agents/issue-tracker.md
copy_doc "$templates/domain.md" docs/agents/domain.md

# --- Agent skills block ---------------------------------------------------------
# Edit CLAUDE.md if it holds real content; edit AGENTS.md if CLAUDE.md only
# imports it (or is absent); create AGENTS.md plus a CLAUDE.md importing it when
# neither exists.
if [ -f CLAUDE.md ] && grep -qvE '^[[:space:]]*(@AGENTS\.md)?[[:space:]]*$' CLAUDE.md; then
  target=CLAUDE.md
else
  target=AGENTS.md
  [ -f AGENTS.md ] || printf '# Agent Instructions\n' >AGENTS.md
  [ -f CLAUDE.md ] || printf '@AGENTS.md\n' >CLAUDE.md
fi

begin='<!-- BEGIN AGENT SKILLS (beads-workflow) -->'
end='<!-- END AGENT SKILLS (beads-workflow) -->'
print_block() {
  cat <<EOF
$begin
## Agent skills

Task tracking uses bd (beads). Claude's SessionStart hook loads its workflow context via \`bd prime\`; any other agent runs \`bd prime\` before touching issues.

### Issue tracker

Beads: specs are epics and tickets are their children, in the local bd database. See \`docs/agents/issue-tracker.md\`.

### Domain docs

Single-context: \`GLOSSARY.md\` and \`docs/adr/\` at the repo root. See \`docs/agents/domain.md\`.
$end
EOF
}
block="$(print_block)"

if grep -qF "$begin" "$target"; then
  tmp="$(mktemp)"
  BLOCK="$block" awk -v b="$begin" -v e="$end" '
    $0 == b { print ENVIRON["BLOCK"]; skip = 1; next }
    $0 == e { skip = 0; next }
    !skip { print }
  ' "$target" >"$tmp"
  mv -f "$tmp" "$target"
  say "Updated the Agent skills block in $target"
elif grep -q '^## Agent skills' "$target"; then
  warn "$target already has an '## Agent skills' section not written by this script; leaving it. Point it at docs/agents/issue-tracker.md by hand."
else
  printf '\n%s\n' "$block" >>"$target"
  say "Added the Agent skills block to $target"
fi

say "Done: $root"
echo "    Review and commit: git status"
echo "    Then in Claude Code: /grill-with-docs -> /to-spec -> /to-tickets -> /implement-spec"
