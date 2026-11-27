# Issue tracker: Beads (bd)

Issues and specs for this repo live in its local Beads database (`.beads/`), managed with the `bd` CLI. Nothing leaves the machine; there is no remote tracker. `bd prime` prints bd's own workflow rules and runs at session start.

## Shapes

- **Spec**: one issue of type `epic`. Its description is the whole spec (the `/to-spec` template).
- **Ticket**: one `task` (or `bug`/`feature`) per ticket, created as a **child** of its spec epic with `--parent`. Children get hierarchical ids: `<epic-id>.1`, `<epic-id>.2`, …
- **Ticket body**: the description holds `## Parent` (the epic id and title), `## What to build`, and the user stories it covers. Acceptance criteria go in the separate `--acceptance` field as a `- [ ]` checklist, not in the description.
- **Blocking edge**: a `blocks` dependency. `bd ready` lists only issues whose blockers are all closed.
- **Labels**: the triage role (`ready-for-agent`, …) and the lead agent (`agent:<name>`, one per relay member).
- **Reference**: an issue id such as `myapp-a3f.2`. Name a ticket's branch after its id (`myapp-a3f.2`) and a spec's integration branch `<epic-id>-integration`, so `/code-review` can find the spec from the branch name.

## Conventions

Write multi-line text through a file or stdin (`--body-file -`, `--acceptance` with a heredoc), never `bd edit`, which opens an editor and hangs.

- **Create a spec**: `bd create --type epic --title "..." --labels ready-for-agent --body-file - --silent <<'EOF' … EOF` (prints the new id).
- **Create a ticket**: `bd create --parent <epic-id> --type task --title "..." --labels ready-for-agent,agent:<name> --acceptance "$(cat <<'EOF' … EOF)" --body-file - --silent <<'EOF' … EOF`. Create tickets in dependency order (blockers first) so blockers have ids.
- **Blocking**: `--deps blocked-by:<id>,<id>` on create, or `bd dep add <ticket> --blocked-by <blocker>` afterwards.
- **Read**: `bd show <id>` (add `--json` to parse). It shows description, acceptance, labels, dependencies and comments.
- **List a spec's tickets**: `bd children <epic-id>` (includes closed ones).
- **Frontier**: `bd ready --parent <epic-id>`: open, unblocked tickets under the spec.
- **Claim**: `bd update <id> --claim` (assignee = you, status = `in_progress`).
- **Comment**: `bd comments add <id> "..."` (or `-f <file>`).
- **Labels**: `bd update <id> --add-label X --remove-label Y`.
- **Close**: `bd close <id> --reason "..."`. Several at once: `bd close <id1> <id2> …`. Close the epic only when every child is closed.

## Who writes to bd

The orchestrating session owns ticket state: claim, comment, label, close. Sub-agents working in worktrees read their ticket with `bd show <id>` and report back; they do not write to bd. The embedded database takes a lock per write, so parallel writers from many worktrees contend for it.

## Pull requests

There are none: work closes by merging the ticket branch into the integration branch, then into the main branch, and closing the issues with `bd close`. When a skill says "open a draft PR", skip it unless the user asks for one.

## When a skill says "publish to the issue tracker"

Create the spec as an epic, or the tickets as its children, as above.

## When a skill says "fetch the relevant ticket"

`bd show <id>`. The user normally passes the id directly; `bd search <words>` finds one by title.

## Wayfinding operations

Used by `/wayfinder`, if installed. The **map** is an epic with one **child** issue per ticket.

- **Map**: an epic labelled `wayfinder:map`, holding the Notes / Decisions-so-far / Fog body.
- **Child ticket**: `bd create --parent <map-id> --labels wayfinder:<type>` (`research`/`prototype`/`grilling`/`task`), with the question in the description.
- **Blocking**: as above.
- **Frontier query**: `bd ready --parent <map-id> --unassigned`; first by id wins.
- **Claim**: `bd update <id> --claim`, the session's first write.
- **Resolve**: `bd comments add <id> "<answer>"`, `bd close <id>`, then append a context pointer (gist + id) to the map's Decisions-so-far with `bd update <map-id> --body-file -`.
