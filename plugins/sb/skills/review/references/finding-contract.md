# Finding Contract

Use this contract for independent reviewer drafts, Main's validation, and the consolidated review. Principles supply judgment criteria; this file owns review evidence, handoff, and explanation.

## Evidence and Handoff

For each actionable candidate, give Main the following evidence.

- Precise location and the owning judgment axis.
- Expected behavior or design criterion and the concrete case that supports the finding.
- Evidence with provenance, such as source version and location, requirement, history, or observed command result.
- The strongest checked counterevidence and its effect on the claim, plus any missing evidence.
- The smallest safe correction and the focused check that would distinguish it.
- Provisional severity justified by the consequence.

For diff/PR reviews with a comparison baseline, also classify the relation as `introduced`, `worsened`, `newly_exposed`, `pre_existing`, `unrelated`, or `unknown`. Only the first three are blocker-eligible, with a reachable trigger, material consequence, and counterevidence that does not defeat the claim. A review without a comparison baseline uses contract relevance instead. Incomplete proof stays unresolved or low-confidence rather than becoming a blocker by default.

Use the assigned principle for axis-specific judgment and evidence.

Account for every selected axis and explicitly raised concern as a candidate finding, supported good-as-is conclusion, or unresolved result. Main records each distinct candidate's disposition internally: accepted, rejected with checked evidence or a concrete cost/tradeoff reason, or unresolved with missing evidence. Consolidate duplicates under the axis that owns the root cause and preserve the merged claim's disposition. A no-findings conclusion states the relevant scope and defeating evidence. Agreement among reviewers who share evidence or assumptions does not add independent support.

Use the caller's severity scale when supplied. Otherwise judge severity by the demonstrated consequence, likelihood, and urgency. Main finalizes severity consistently across axes. Optional improvements remain non-blocking even when the user requests their implementation.

Stable finding/evidence IDs are needed for an audit exchange; ordinary reviews can use precise locations and provenance without an ID ledger.

## Explain Findings for the Recipient

Lead with the judgment the user requested and any must-fix consequence. Order findings by impact. Distinguish behavioral issues from design improvements and optional suggestions from blockers.

Explain each finding through its concrete consequence, decisive evidence, and smallest useful correction. A single sentence can suffice. For a bug, show how a reachable input or sequence violates the expected behavior. For a design concern, use a real caller or representative change to show what someone must know, repeat, or coordinate and how the proposal helps. A demonstrated design cost can justify a suggestion even when behavior is correct.

Distinguish observations from inferences and proposals. Include counterevidence, constraints, alternatives, and uncertainty when they affect the decision. Explain a retained choice or open question when the user asked about it or it changes the recommendation. If nothing needs changing, briefly state what was checked and why it holds.

Show a before/after sketch only when it clarifies the change. A short call tree, local diff, or state transition can show how responsibility moves. Use actual symbols and label proposed behavior. If using calldiff, distinguish its output from a sketch inferred from source.

For a general code or PR review, consider whether an existing API, builtin, or direct implementation would preserve the contract while reducing caller obligations or coupling. Use [Caller Obligations](../../principle-caller-obligations/SKILL.md) and [Simplicity and Coupling](../../principle-simplicity-and-coupling/SKILL.md). Include the alternative alongside the finding when the benefit is concrete.

### Review Completion

Main checks the answer against the evidence and the accepted findings, including design improvements. When merging related findings, preserve each distinct conclusion, its decisive reason, and any material uncertainty.

Use a fresh [`general`](../../../roles.md) reader only when the user asks for an independent check of the explanation or combining findings risks losing a consequential distinction. Give the reader the draft, relevant conclusions, evidence, and limits. The reader checks the supplied text for omissions without tools or source review. Main resolves gaps and owns the final wording. Edits that preserve meaning need no further check.

The separate [Packet Audit Protocol](packet-audit.md) governs material unresolved disputes about evidence.
