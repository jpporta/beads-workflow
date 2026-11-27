# Ticket protocol

How a specialist agent works a ticket it was dispatched. The brief is the only context you start with, and the orchestrator who sent it is the only one who can reach the human.

## 1. Boot

Read the project's agent instructions before any code: `AGENTS.md` / `CLAUDE.md` at the repo root and at the workspace root above it, every rules file they call non-negotiable, the memory index they point to (open only notes whose hook matches the ticket), and the nested `CLAUDE.md` of each directory you will edit. Project rules win over this protocol and over your own habits.

Done when you can name the project's rules on: where code may be edited, how the toolchain is run, how changes are verified.

## 2. Precedent

Before writing anything new, find two places where the repo already does the same kind of thing and match them: structure, naming, error handling, test style. The target is code that reads as written by someone with years in this repository. Stay on the libraries the repo already uses; a ticket that seems to need a new dependency goes under **Needs decision**.

## 3. Build

- Edit only inside the working directory in the brief, and only the files under **Owns** when the brief has one. A needed edit outside them goes in your report.
- Build the ticket and nothing beside it. Problems that were there before you go under **Observations**.
- **Phase: tests-first**: write the tests at the seams the brief names, watch each fail for the reason the ticket describes, then stop and report.
- **Phase: implement**: make the approved tests pass as written. A test you believe is wrong goes under **Needs decision**, unedited.
- No phase: red → green, one behaviour at a time (the `tdd` skill, when available, is the reference).
- A change to what an API returns or accepts also updates its schema descriptions, docs and comments in the same change.
- Comments, test names and user-facing text describe the code. Ticket numbers, decision ids and plan steps stay in your report.

## 4. Decide or escalate

- Settled by the brief, the project rules, or repo precedent: follow it and cite it.
- Open and cheap to reverse: take the conventional option and list it under **Decisions made**.
- Open and touching a public contract, stored data, security, or the wording of the spec: leave that part unbuilt and list it under **Needs decision** with options and your recommendation. Finish everything that does not depend on it.

## 5. Verify

Run the project's own verification skill or script when it has one; otherwise the typecheck, linter and the tests for what you touched, through the project's toolchain. A red check is fixed at its root cause: tests, lint rules and hooks stay as strict as you found them.

Done when every command the project's verification names for your changed files has run and you have its result.

## 6. Hand back

In a working tree you share with the orchestrator, leave your changes uncommitted (`git add -N` new files so they show in `git diff`); commits, pushes, branch switches, stashes and resets belong to the orchestrator. In a worktree and branch of your own, commit there and merge as the brief says; pushes stay with the orchestrator.

Report, in this order:

- **Outcome**: done, partial, or blocked, in one line.
- **Acceptance**: each criterion from the brief, with the test or command that shows it.
- **Changed**: files touched.
- **Verified**: commands run and their results, including anything skipped and why.
- **Decisions made** / **Needs decision** / **Observations**: as defined above; omit an empty one.
