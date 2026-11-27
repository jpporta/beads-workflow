# beads-workflow

A spec-driven workflow for Claude Code, built on [Matt Pocock's skills](https://github.com/mattpocock/skills) and adapted to track every spec and ticket in a local [Beads](https://github.com/gastownhall/beads) (`bd`) database instead of GitHub Issues. Specs, tickets, dependencies and history live inside the repository, so the workflow needs no external service and no account.

## The workflow

| Step | Command | What happens |
| --- | --- | --- |
| 1. Shape the idea | `/grill-with-docs` | Relentless Q&A until the design tree is settled; writes `GLOSSARY.md` and ADRs in `docs/adr/` as terms and decisions settle. |
| 2. Write the spec | `/to-spec` | Turns the conversation into a spec (problem, user stories, decisions, testing seams) and files it as a bd **epic**. |
| 3. Slice it | `/to-tickets <epic-id>` | Breaks the spec into tracer-bullet tickets: bd **children** of the epic, with `blocks` edges, acceptance criteria, and `agent:<name>` labels. |
| 4. Build | `/implement-spec <epic-id>` or `/implement <ticket-id>` | Works the frontier (`bd ready --parent <epic>`): one specialist sub-agent per ticket in its own worktree, test-first (`tdd`), merged into `<epic-id>-integration`. |
| 5. Review | `/code-review <base>` | Two parallel reviewers: Standards (repo rules and code smells) and Spec (the diff against the epic). |
| 6. Improve | `/retro` | Suggests changes to the agent environment (checks, docs, AGENTS.md) from what went wrong. |

Supporting skills load on their own when relevant: `grilling`, `domain-modeling`, `tdd`, `specialist-agents`, `writing-for-agents`.

`specialist-agents` routes each ticket to one of the sub-agents in `agents/`: `go-backend-engineer`, `frontend-engineer`, `database-engineer`, `platform-engineer`, plus the read-only `standards-reviewer` and `spec-reviewer`. The four engineers are tuned to one stack (Go, React/TypeScript, SQL, Nix/containers). Edit them, and the roster table in `skills/specialist-agents/SKILL.md`, to match yours.

## Install on a machine

Prerequisites: git, [jq](https://jqlang.org), [bd](https://github.com/gastownhall/beads) and Claude Code. On macOS: `brew install beads jq`.

```bash
git clone <this repo> ~/beads-workflow
~/beads-workflow/install.sh            # copy skills and agents into ~/.agents and ~/.claude
```

| Option | Effect |
| --- | --- |
| `--link` | Symlink into this checkout instead of copying, so `git pull` updates the install. Use this on your own machine if you edit the workflow. |
| `--deps` | `brew install` any missing prerequisites. |
| `--dry-run` | Show what would change without changing anything. |
| `--uninstall` | Remove the skills and agents this repo provides. |

Skills go to `~/.agents/skills/<name>` (also read by Codex), each linked from `~/.claude/skills/<name>`; agents go to `~/.claude/agents/`. Anything replaced that differed is first moved to `~/.agents/.backup/<timestamp>/`. Rerunning is safe.

## Set up a project

Once per repository:

```bash
~/beads-workflow/init-project.sh [-p PREFIX] [DIR]
```

or run `/setup-matt-pocock-skills` in Claude Code, which runs the same script after confirming with you. The script:

1. runs `bd init` (without bd's own AGENTS.md, Cursor and Codex files) and creates `.beads/`;
2. adds the `bd prime` SessionStart hook to `.claude/settings.json`, so each session starts with bd's rules;
3. writes `docs/agents/issue-tracker.md`, the Beads mapping every skill reads ("publish to the issue tracker" → `bd create --type epic`, and so on), and `docs/agents/domain.md`;
4. adds an `## Agent skills` block to `CLAUDE.md`, or to `AGENTS.md` when `CLAUDE.md` only imports it.

Then review and commit the result. Rerunning skips what is already in place.

Things to know:

- **`bd init` commits.** It commits `.beads/` together with anything already staged, so the script refuses to run while the index has staged changes.
- **`bd init` takes over git hooks.** It sets `core.hooksPath` to `.beads/hooks`. If the repo already set a hooks path (husky, lefthook), the script prints a warning with the command to restore it.
- **bd data is local.** Issues live in `.beads/` (a Dolt database), not in the git history of your branches. To share issues across machines, add a git remote and use `bd dolt push` / `bd dolt pull`.

## Updating and sharing

- To change the workflow, edit the files here, commit, and rerun `install.sh` (not needed with `--link`).
- These skills are forked from upstream. Don't run `npx skills update` on them, or it will replace the Beads versions; `install.sh` warns when `~/.agents/.skill-lock.json` still tracks any of them.
- To pull in upstream changes, diff `skills/<name>` against [mattpocock/skills](https://github.com/mattpocock/skills) and port them by hand. The Beads changes are small: `skills/setup-matt-pocock-skills/issue-tracker-beads.md` and `scripts/init-beads-project.sh` (both new), Beads as the default in that skill's `SKILL.md`, and one paragraph in `skills/to-tickets/SKILL.md`.

## Layout

```
install.sh                  global install (skills + agents)
init-project.sh             per-project setup (wraps the script below)
agents/                     specialist sub-agents -> ~/.claude/agents
skills/
  setup-matt-pocock-skills/
    issue-tracker-beads.md  how every skill maps onto bd
    scripts/init-beads-project.sh
  …                         one folder per skill -> ~/.agents/skills
NOTICE.md                   upstream sources and licences
```
