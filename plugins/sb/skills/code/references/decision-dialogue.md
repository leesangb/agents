# Decision Dialogue

Main owns the user conversation and the fixed Outcome Contract. A planning thinker can identify choices that need the user’s input.

## Eligibility

An unresolved decision is eligible only when **all** of these gates pass:

1. Discoverable facts have been investigated from code, documentation, history, logs, or other available evidence.
2. At least two credible answers remain.
3. The answer materially changes the Outcome Contract, top-level assembly, interface, ownership, dependency direction, or verification meaning.
4. The current request, evidence, and a reasonable default within the granted scope cannot resolve the choice. A technical alternative is not automatically a human decision; Main can choose an implementation recommendation that preserves the accepted outcome and obligations.

Main or an explorer investigates discoverable facts before asking the user.

An unresolved discoverable prerequisite is evidence or a fact still needed to evaluate a later branch. It is not an eligible user decision. `ready` requires both no unresolved discoverable prerequisite **and** no eligible decision. A `needs-decisions` design tree may show a discoverable prerequisite blocking a later branch, and its eligible frontier may therefore be empty; Main resolves that prerequisite from evidence before presenting any user question.

## Tagged Result

`architecture-plan` returns exactly one of these results, never both:

```text
ready
  plan: the complete technical plan in the architecture-plan output format

needs-decisions
  design tree: resolved decisions, unresolved prerequisites, branches, and dependencies
  eligible frontier: the currently eligible decisions only (possibly empty while a discoverable prerequisite is unresolved)
```

Each frontier item includes:

```text
ID; prerequisites; kind (`contract-shaping` | `implementation recommendation`);
evidence; credible options; recommended answer and reason; plan consequence
```

Every frontier item has passed the gates above, so Main asks the user about each one. The kind states how the answer binds the plan. A `contract-shaping` answer is fixed for the writer. An `implementation recommendation` answer sets the direction, and the writer may adapt it while preserving the contract.

## Relay and Rounds

- If the eligible frontier is non-empty, Main presents it as a numbered batch, preserving each planner-provided ID, evidence, options, recommendation, and consequence.
- If the frontier is empty because a discoverable prerequisite remains, Main investigates that prerequisite without asking the user, then resumes the same planning thinker with the new evidence. This resume is not a dialogue round.
- Main returns the user's answers by decision ID to the same planning thinker. The thinker records them, recomputes the design tree, and returns `ready` or a new `needs-decisions` result. The thinker never addresses the user directly.
- Ask independent questions together. Resolve prerequisites before asking about dependent choices. If a round yields no new evidence, follow [Planning and Resuming](planning.md).
- Reuse the same planning thinker while resolving the same design tree. Start a fresh planner after a material reframe or stale evidence; never reuse a planning thinker for review.

Answers resolve their specific decisions. Main presents the complete `ready` plan and applies [Planning and Resuming](planning.md): continue an already-authorized implementation request, return a planning-only deliverable, or pause only the step that needs new authority. Do not append an automatic final plan-approval gate to a resolved dialogue.
