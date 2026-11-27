---
name: specialist-agents
description: Roster of specialist sub-agents and the rules for tagging tickets with one and dispatching tickets to them. Use when breaking work into tickets, when implementing a ticket that carries an `Agent:` tag or `agent:` label, or when the user asks to use specialists or sub-agents for implementation.
---

# Specialist agents

A ticket is **tagged** with the specialist that leads it; the session running the work is the **orchestrator** and **dispatches** each ticket to its tagged agent. The agents live in `~/.claude/agents/`; what every implementer does with a ticket is in [`TICKET-PROTOCOL.md`](TICKET-PROTOCOL.md), which they load themselves, so a brief never restates it.

## Roster

| Agent | Leads tickets whose weight is in |
| --- | --- |
| `go-backend-engineer` | Go services: GraphQL/HTTP API, auth and middleware, domain services, telemetry |
| `frontend-engineer` | React/TypeScript screens: components, forms, data hooks, i18n, permission gating |
| `database-engineer` | Schema and data: migrations, constraints, seeds, grants, repositories, expand–contract |
| `platform-engineer` | Dev environment and delivery: Nix flakes and dotfiles, containers, CI workflows, Makefiles |
| `standards-reviewer` | Read-only review: the diff against the repo's documented standards |
| `spec-reviewer` | Read-only review: the diff against the ticket, plus a ship assessment |

## Tagging (when writing tickets)

- Every ticket gets one **lead**: the agent whose row holds the ticket's hardest part. The lead owns the whole vertical slice, including the thin parts in other layers. Tagging never reshapes a slice into a layer.
- A slice with two heavy halves gets a **relay** of two agents in order, `Agent: go-backend-engineer → frontend-engineer`: the first lands the contract, the second consumes it.
- A ticket no row fits is tagged `general-purpose`. A ticket that is a decision, research or grilling is tagged `human`: it runs in the main session with the user.
- Local ticket files carry an `**Agent:** <name>` line under `**Blocked by:**`. A real tracker carries the label `agent:<name>` (one label per relay member, order stated in the body).

## Dispatching (when implementing)

1. Read the ticket's tag. Untagged: pick the lead from the roster and say which you picked.
2. Settle with the user, before dispatch, everything the ticket leaves open that the user would want to decide. Agents cannot ask the user.
3. Send the brief (below) to the tagged agent as its `subagent_type`. Tickets on the frontier run in parallel only when their file ownership is disjoint; otherwise in sequence.
4. When the user wants to approve tests first, dispatch with `Phase: tests-first`, show the user the tests, then dispatch again with `Phase: implement`.
5. On return, relay every **Needs decision** item to the user. Answer one yourself only by citing repo precedent.
6. The orchestrator keeps: the full verification run, the review, the commit, and the ticket's status in the tracker.
7. Review with `standards-reviewer` and `spec-reviewer` in parallel, each given the diff command, the ticket, and the approved decisions.

Done when every acceptance criterion in the ticket has evidence in an agent report or in your own verification run.

## The brief

A brief carries only what the agent cannot find by looking:

- **Ticket**: its id or path, and the acceptance criteria verbatim.
- **Where**: working directory (the worktree), branch, and the commit the work starts from.
- **Phase**: `tests-first`, `implement`, or omitted for the whole red → green loop.
- **Owns**: the files or directories this agent may edit, when another agent shares the worktree.
- **Approved decisions**: what the user already settled, so it is neither re-opened nor flagged.
- **Read first**: project notes relevant to this ticket that the project's router would not lead to.
- **Out of scope**: neighbouring tickets the agent should leave alone.
