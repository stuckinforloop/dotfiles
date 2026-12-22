---
name: ostep-explainer
description: Write OSTEP-style technical explainers and decision workbooks from low-level primitives up, grounded in real code and customer empathy. Use when teaching a bug, protocol, or system mechanism from first principles, producing an issue/PR decision workbook with multi-option tradeoffs, or turning a dense architecture problem into an intuitive deep dive.
disable-model-invocation: true
---

Write technical documents modeled on *Operating Systems: Three Easy Pieces* (`cpu-intro`): build intuition from low-level primitives before touching abstractions, tie every failure to real human pain, ground every claim in real code or live traces, and earn every tradeoff option.

Choose the mode from the user's ask (copyable skeletons live in [`TEMPLATE.md`](TEMPLATE.md)):
- **Deep-Dive Chapter** — one hard concept, bug, or protocol that the reader does not yet intuit.
- **Decision Workbook** — a numbered set of issues, PR comments, or design choices that the reader will review and mark `[x]` on.

## Process

### 1. Ground in primary facts before writing
Read the actual source files, configs, specs, or live logs for every topic covered. Cite exact file paths, line numbers, constants, struct fields, and wire formats from the codebase. When live reproduction evidence exists, include verbatim command/output snippets.

*Completion criterion:* Every code block, constant, and line number in the draft comes directly from verified files or live tool output.

### 2. Anchor with customer empathy and the Crux
Open with a concrete human moment — a real customer, engineer, or on-call responder hitting the failure in production — so the reader feels *why* the problem matters before learning any protocol jargon. Use a real incident when a source exists; otherwise label the story as hypothetical, and never invent a named customer. Follow immediately with a single **CRUX OF THE PROBLEM** callout phrasing the core engineering tension as one sharp question.

*Completion criterion:* A reader unfamiliar with the subsystem understands the customer impact and the central question in under 60 seconds.

### 3. Teach from low-level primitives up
Never assume the reader remembers an acronym or subsystem contract.
- Spell out every acronym on first use (`SDS` = Secret Discovery Service, `HCM` = HttpConnectionManager, `CAS` = Compare-And-Swap, `IRSA` = IAM Roles for Service Accounts).
- Unpack the underlying **primitives** first (bytes on the wire, OS processes/memory tables, cryptographic immutability, TCP/TLS handshakes, pull vs. push streams, lock/cache lifecycles) in numbered subsections (`1.1`, `1.2`, ...).
- Use **ASIDE** boxes for high-value side facts ("why can't you extend a cert in place?") and **TIP** boxes for durable systems principles ("separate mechanism from policy", "never cache across two processes without an expiry/push contract").

*Completion criterion:* Zero unexplained acronyms or assumed protocol behaviors remain before the bug is introduced.

### 4. Make state visible with real structs, ASCII diagrams, and clock-tick traces
Show the exact data structure or code block from the repo where the assumption breaks, then make execution visible over time:
- Draw **ASCII architecture / packet-flow diagrams** showing process boundaries, caches, and message direction.
- For temporal, concurrency, caching, or lifecycle bugs, include a **clock-tick trace table** (`Time | Actor | Process A State | Process B State | Outcome`) comparing **Before (broken)** against **After (fixed)**.

*Completion criterion:* Every bug has a visual execution trace showing the exact moment the invariant breaks.

### 5. Separate mechanism from policy, and earn every option
When proposing solutions, distinguish low-level **mechanisms** (plumbing, data structures, locks, wire messages) from high-level **policies** (thresholds, TTLs, eviction rules, retry rules).

When an item has **two or more options / tradeoffs**, give **every** option full treatment:
- Concrete **code / config / diagram** showing what that option actually changes (not a vague one-liner for Option B or C).
- Explicit **Pros**, **Cons / Failure Modes**, **Scope / Effort**, and **Choose this when...** guidance in a comparison table.
- A clear recommendation paired with an actionable `> **Your Decision:**` checkbox block (and timing/notes slots in workbooks).

*Completion criterion:* Every option listed in a decision block is explained with enough mechanical and tradeoff detail that the reader can choose intelligently without asking follow-up questions.

### 6. Audit before handing back
Check the finished document against five gates:
1. **Customer empathy present** on the chapter / every workbook item.
2. **Primitives taught before the bug** — acronyms expanded, process/wire mechanics clear.
3. **Visual trace included** — ASCII diagram and/or clock-tick table grounded in real code.
4. **All options earned** — every Option A / B / C has concrete mechanics and balanced tradeoffs.
5. **Structure intact** — headings, links, anchors, and existing `[x]` decisions verified by command.
