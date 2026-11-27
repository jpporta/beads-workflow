---
name: implement
description: "Implement a piece of work based on a spec or set of tickets."
disable-model-invocation: true
---

Implement the work described by the user in the spec or tickets.

If the user passes a ticket reference, fetch it from the issue tracker and state its title before starting. If the reference is ambiguous, ask.

If a ticket carries an `Agent:` tag or `agent:` label, or the user asks for sub-agents, call the Skill tool with "specialist-agents" and dispatch the ticket as it says; the steps below then describe what the dispatched agent and you cover between you.

Call the Skill tool with "tdd" where possible, at pre-agreed seams.

Run typechecking regularly, single test files regularly, and the full test suite once at the end.

Once done, call the Skill tool with "code-review" to review the work.

Commit your work to the current branch.

When the work changes what the user sees, end by showing it: a capture of each changed screen from the project's screen or screenshot tool.
