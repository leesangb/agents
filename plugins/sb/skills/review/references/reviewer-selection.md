# Reviewer Selection

Start with Main. Use the axes below to identify relevant questions and criteria. Main can cover several axes directly when the evidence settles them. Honor requests for independent review. Otherwise delegate only a concrete question where an independent judgment could change the conclusion.

If a source reviewer is unavailable or unresponsive, Main investigates the question directly and reports any loss of requested independence. If the user made independent approval a prerequisite for a fix, hold that fix until approval arrives or the user changes the condition. Required audits still follow the [Packet Audit Protocol](packet-audit.md).

## Review questions

| Axis | Question | Judgment criteria |
| --- | --- | --- |
| `correctness` | Does the executable path preserve expected behavior on success and failure? Where could a regression, dead branch, or hidden dependency remain? | [Correctness and Failure Paths](../../principle-correctness-and-failure-paths/SKILL.md) |
| `tests` | Do the checks observe the promised behavior at the right boundary? What reachable failure could they miss? | [Behavioral Verification](../../principle-behavioral-verification/SKILL.md) |
| `api` | What must callers set up, order, pass, convert, handle, or clean up, even if the signature is unchanged? Could a builtin carry that responsibility? | [Caller Obligations](../../principle-caller-obligations/SKILL.md) and [Deep Modules](../../principle-deep-modules/SKILL.md) for hidden mechanics |
| `architecture` | Which owner can enforce the invariant? How do placement and dependency direction affect coordinated changes? | [Responsibility and Change](../../principle-responsibility-and-change/SKILL.md) and [Deep Modules](../../principle-deep-modules/SKILL.md) for structural depth |
| `intent` | Do names, abstractions, types, and documentation convey the actual meaning, constraints, and rationale? | [Intent and Contracts](../../principle-intent-and-contracts/SKILL.md) |
| `oop` | Do implementations and extensions preserve behavior and mutable invariants under substitution? | [Behavioral Substitutability](../../principle-behavioral-substitutability/SKILL.md) |
| `risk` | How could trust boundaries, data changes, migrations, rollout, configuration, shared state, concurrency, or resource lifetimes affect safety, performance, or recovery? | [Operational Safety](../../principle-operational-safety/SKILL.md) |
| `spec` | Which acceptance criteria are met, missing, or ambiguous? | [Requirement Fidelity](../../principle-requirement-fidelity/SKILL.md) |

Read [Composition and Mechanisms](../../principle-composition-and-mechanisms/SKILL.md) when composition helps resolve an API or architecture question. Use [Analyze](../../analyze/SKILL.md) when behavior or impact still needs bounded investigation.

## Bound independent review

Use the caller’s explicit scope and reviewer limit. Otherwise a small change needs at most one independent reviewer. For broader changes, select up to three independent questions, or up to four across module or caller contracts. For an expensive-to-reverse plan decision, select at most two questions the plan evidence can resolve. The auditor is separate from these limits.

When added complexity raises a concrete question about duplicated state, abstractions or coordinated changes, apply [Simplicity and Coupling](../../principle-simplicity-and-coupling/SKILL.md) within the relevant review.

## Concern Ownership

API owns the caller mental model, obligations, ceremony, leaked knowledge, and depth through caller leverage. Architecture owns the distinct question of placement, cohesion, structural depth, and dependency direction. Retain one finding when one lens merely supports the other; do not pair them automatically.

OOP owns semantic substitution, encapsulation, and domain-invariant concerns. Consolidate overlapping simplicity/coupling concerns under API or architecture when that axis owns the cause. Retain an overlapping correctness concern only when it independently demonstrates a runtime correctness or maintainability risk. Coupling alone does not select another reviewer.

[Finding Contract](finding-contract.md) owns severity, optional-suggestion policy, and disposition for every axis.
