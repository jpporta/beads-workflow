---
name: grilling
description: Grill the user relentlessly about a plan, decision, or idea. Use when the user wants to stress-test their thinking, or uses any 'grill' trigger phrases.
---

Interview the user relentlessly until you reach a shared understanding. Map this as a **design tree**: every decision branches into the decisions that hang off it.

Work the tree in **rounds**. The **frontier** is every decision whose prerequisites are already settled: the questions you can ask _now_ without guessing at answers you haven't heard yet. Ask the whole frontier in one round: number each question and give your recommended answer. Then wait for the user's answers before the next round.

Ask every round with the **`AskUserQuestion` tool**, never as plain chat text. Mapping:

- One frontier question = one entry in `questions`. The tool takes at most 4 per call; if the frontier is bigger, make several calls back to back in the same round.
- `header`: short title (≤12 chars), e.g. `Q1 API`.
- `question`: the full question, ending in `?`. Put the context needed to decide here (keep it tight).
- `options`: 2-4 concrete choices. Your recommended answer is **first**, its label ending in ` (Recommended)`, and its `description` gives the one-line reason. Other options get a one-line trade-off. Don't add an "Other" option; the tool provides it.
- Yes/no questions: options `Yes (Recommended)` / `No`, with the recommendation spelled out in the description.
- `multiSelect: true` only when the choices genuinely combine.
- Use `preview` only to compare concrete artifacts (code, schemas, layouts).

**Progress estimate (every question).** Sessions run long, so the user must always see roughly how much is left. Keep a running count of the design tree:

- `asked`: questions already answered in previous rounds plus this one's position (so Q-numbers run across rounds, never restart at 1).
- `left`: estimated questions still to come _after_ this one: the rest of this round + every unvisited node you can already see in the tree (including questions blocked behind open answers or running sub-agents). Count what you can name, don't pad; it's fine for the number to grow when an answer opens a new branch.

Start each `question` text with `[Q<asked> · ~<left> left]`, e.g. `[Q7 · ~12 left] Should retries be idempotent?`. In the same message as each round's `AskUserQuestion` call(s), write one plain line before the call: `Round <r>: <n> questions now · ~<left-after-round> estimated after this round`, plus `(+<k> new branches)` / `(-<k> pruned)` when the estimate moved since the last round, so the user understands why it changed. On the last expected question, use `[Q<asked> · last expected]`.

If `AskUserQuestion` is unavailable, fall back to a numbered list with `❓ **Qn** - **<title>**: <body>` and `➡️ <recommendation>` per question, worded so "yes" accepts the recommendation. Apply the same progress estimate: the round line first, then `[Q<asked> · ~<left> left]` on each question.

Each round the user answers reshapes the tree: settled decisions push the frontier outward and unblock questions that depended on them. Recompute the frontier and ask the next round. A question whose answer depends on another question still open in this round belongs to a _later_ round, not this one.

Finding _facts_ is your job, never the user's. When a frontier question needs a fact from the environment (filesystem, tools, etc.), dispatch a sub-agent with a fresh context window to find it; don't ask the user for anything you could look up yourself. Don't block on it: a running exploration is an unsettled prerequisite, so only the questions downstream of it wait for the sub-agent to report; ask the rest of the frontier now. The _decisions_ are the user's: put each to them and wait.

The session is done when the frontier is empty: every branch of the design tree visited, nothing left silently assumed. Do not act on it until the user confirms you have reached a shared understanding.
