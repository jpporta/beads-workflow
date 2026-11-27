#!/usr/bin/env bash
# Install the beads workflow for the current user:
#   skills -> ~/.agents/skills/<name>, linked from ~/.claude/skills/<name>
#   agents -> ~/.claude/agents/<name>.md
#
# Usage: ./install.sh [--link] [--deps] [--dry-run] [--uninstall]
#   --link       symlink to this checkout instead of copying, so `git pull` updates the install
#   --deps       install missing prerequisites (bd, jq) with Homebrew
#   --dry-run    print what would change, change nothing
#   --uninstall  remove the skills and agents this repo provides
#
# Anything it would replace that differs from this repo is moved to
# ~/.agents/.backup/<timestamp>/ first. Safe to rerun.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
agents_home="$HOME/.agents/skills"
claude_skills="$HOME/.claude/skills"
claude_agents="$HOME/.claude/agents"
backup="$HOME/.agents/.backup/$(date +%Y%m%d-%H%M%S)"

link=0 deps=0 dry=0 uninstall=0
for arg in "$@"; do
  case "$arg" in
    --link) link=1 ;;
    --deps) deps=1 ;;
    --dry-run) dry=1 ;;
    --uninstall) uninstall=1 ;;
    -h|--help) sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

say() { printf '==> %s\n' "$*"; }
run() { if [ "$dry" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

# Move $1 aside into the backup dir, keeping its path relative to $HOME.
backup_path() {
  local rel="${1#"$HOME"/}"
  run mkdir -p "$(dirname "$backup/$rel")"
  run mv -f "$1" "$backup/$rel"
  say "Backed up $1 -> $backup/$rel"
}

# True when $1 already is what we would install from $2.
same() {
  if [ "$link" -eq 1 ]; then
    [ -L "$1" ] && [ "$(readlink "$1")" = "$2" ]
  else
    [ -e "$1" ] && [ ! -L "$1" ] && diff -rq "$1" "$2" >/dev/null 2>&1
  fi
}

place() { # source target
  if same "$2" "$1"; then return; fi
  if [ -e "$2" ] || [ -L "$2" ]; then backup_path "$2"; fi
  if [ "$link" -eq 1 ]; then run ln -s "$1" "$2"; else run cp -R "$1" "$2"; fi
  say "Installed $2"
}

skills=()
for d in "$repo"/skills/*/; do skills+=("$(basename "$d")"); done
agents=()
for f in "$repo"/agents/*.md; do agents+=("$(basename "$f")"); done

# --- uninstall -----------------------------------------------------------------
if [ "$uninstall" -eq 1 ]; then
  for s in "${skills[@]}"; do
    for p in "$claude_skills/$s" "$agents_home/$s"; do
      if [ -e "$p" ] || [ -L "$p" ]; then run rm -rf "$p"; say "Removed $p"; fi
    done
  done
  for a in "${agents[@]}"; do
    if [ -e "$claude_agents/$a" ] || [ -L "$claude_agents/$a" ]; then run rm -f "$claude_agents/$a"; say "Removed $claude_agents/$a"; fi
  done
  say "Uninstalled. Backups of earlier versions, if any, are in ~/.agents/.backup/"
  exit 0
fi

# --- prerequisites ---------------------------------------------------------------
missing=()
command -v git >/dev/null || missing+=(git)
command -v jq >/dev/null || missing+=(jq)
command -v bd >/dev/null || missing+=(beads)
if [ "${#missing[@]}" -gt 0 ]; then
  if [ "$deps" -eq 1 ] && command -v brew >/dev/null; then
    say "Installing with Homebrew: ${missing[*]}"
    run brew install "${missing[@]}"
  else
    echo "Missing prerequisites: ${missing[*]}" >&2
    echo "  macOS: brew install ${missing[*]}   (or rerun with --deps)" >&2
    echo "  bd elsewhere: https://github.com/gastownhall/beads" >&2
    exit 1
  fi
fi
command -v claude >/dev/null || echo "Note: the claude CLI is not on PATH; the skills install anyway." >&2

# --- skills ------------------------------------------------------------------------
run mkdir -p "$agents_home" "$claude_skills" "$claude_agents"
for s in "${skills[@]}"; do
  place "$repo/skills/$s" "$agents_home/$s"
  # ~/.claude/skills/<name> points at the shared copy, as `npx skills` lays it out.
  want="../../.agents/skills/$s"
  if [ ! -L "$claude_skills/$s" ] || [ "$(readlink "$claude_skills/$s")" != "$want" ]; then
    if [ -e "$claude_skills/$s" ] || [ -L "$claude_skills/$s" ]; then
      if [ -L "$claude_skills/$s" ]; then run rm -f "$claude_skills/$s"; else backup_path "$claude_skills/$s"; fi
    fi
    run ln -s "$want" "$claude_skills/$s"
  fi
done

# --- agents ------------------------------------------------------------------------
for a in "${agents[@]}"; do place "$repo/agents/$a" "$claude_agents/$a"; done

# --- npx skills lock -------------------------------------------------------------
lock="$HOME/.agents/.skill-lock.json"
if [ -f "$lock" ]; then
  tracked=$(jq -r --argjson names "$(printf '%s\n' "${skills[@]}" | jq -R . | jq -s .)" \
    '.skills | keys[] | select(. as $k | $names | index($k))' "$lock" | tr '\n' ' ')
  if [ -n "$tracked" ]; then
    echo
    echo "Note: ~/.agents/.skill-lock.json still tracks: $tracked" >&2
    echo "      'npx skills update' would overwrite these Beads versions with upstream." >&2
  fi
fi

echo
say "Installed ${#skills[@]} skills and ${#agents[@]} agents ($( [ "$link" -eq 1 ] && echo linked || echo copied ))."
echo "    Set up a project:  $repo/init-project.sh [DIR]"
echo "    or, in Claude Code inside the project: /setup-matt-pocock-skills"
