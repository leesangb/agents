---
name: review
description: Review a diff, PR, implementation, plan, design, or API boundary using shared principles and evidence-backed findings. Covers caller obligations, module depth, builtin alternatives, responsibility boundaries, and conceptual integrity. Main selects useful independent reviews, validates their evidence, and coordinates a separate audit for material disputes, high-impact judgments, or explicit rigorous-audit requests.
---

# Review

Main owns scope, evidence validation, and the final judgment. Review is read-only unless implementation or fixes are already authorized. Use [Shared Principles](../../principles/index.md) to select criteria for the artifact and accepted requirement.

## Evidence for open questions

- When the requested decision is a choice between viable designs with materially different caller obligations or costs, compare them through [Arena](../arena/SKILL.md). Use the submitted designs as candidates where available. Keep design-only reviews read-only.
- At initial verification, and when a behavioral dispute emerges, compare what callers rely on with what the current checks actually observe. Can a concrete, reachable wrong behavior pass those checks? If so, Main runs [Interrogate](../interrogate/SKILL.md) through the public entry point with the smallest case that distinguishes the outcomes. An observed pass can rule out the concern. Carry the result or evidence gap into the review. Existing evidence that already distinguishes the outcomes suffices. Source reviewers stay read-only.

## Workflow

1. **Establish the evidence.** Honor the supplied files, function, PR, diff, or plan; otherwise use the current branch diff or recent task edits, asking only if scope remains unclear. Main completes relevant deterministic verification and records exact results or unavailable checks. Keep the source version stable during independent inspection.
2. **Review behavior and design.** For a general code or PR review, examine observable behavior and assess changed interfaces, ownership, state, abstractions, and names against real callers, even when checks pass. Honor an explicitly narrower scope. Main remains responsible for the full requested coverage.
3. **Choose independent questions.** Use [Reviewer Selection](references/reviewer-selection.md) when the user requests independent review or another perspective could change a conclusion. Main can resolve other questions directly. For each delegated question, use the [Reviewer Assignment](#reviewer-assignment) below.
4. **Validate and consolidate.** Collect any delegated results. Check findings, no-findings conclusions, and user hypotheses against the source, contract, verification, and counterevidence. Resolve gaps directly or with a targeted follow-up. Use the [Finding Contract](references/finding-contract.md) to assess each candidate on its evidence and merge duplicates while preserving distinct reasons.
5. **Audit when warranted.** Follow the [Packet Audit Protocol](references/packet-audit.md) for a material unresolved disagreement, a high-impact judgment needing an independent evidence check, or an explicit request for a rigorous audit.
6. **Apply authorized fixes.** Send the designated writer every validated finding the user authorized for repair. Exclude unresolved findings. Severity sets priority. Apply a severity cutoff only when the user sets one. “Fix blockers” excludes minor bugs. “Fix all bugs” includes them. Include design improvements only when authorized. Delegated fixes use [Implement](../implement/SKILL.md). Preserve validation, types, security, accessibility, and data-loss safeguards. Recheck affected behavior and claims after changes.

When artifact, contract, or evidence changes, version and recheck affected claims/coverage while retaining still-applicable work.

## Reviewer Assignment

Use a fresh [`thinker`](../../roles.md) thread with no inherited conversation for each independent source review. Keep planning threads separate. Supply the original ask or Outcome Contract, scope, artifact version, constraints, applicable instructions, relevant evidence, and the execution limits below. Run independent questions in parallel when useful.

Main provides absolute filesystem paths to the selected principle files and [Finding Contract](references/finding-contract.md), plus the absolute [Shared Principles](../../principles/index.md) index path for conditional fallback lookup. Source reviewers read the selected criteria and finding contract. Follow a linked criterion only when a concrete unanswered question within the assigned scope needs its rule; resolve that link from the source file's directory. For another within-scope question without a direct link, use the supplied index path to locate its owner. Keep the assignment to the selected scope; Main injects its evidence and these execution limits into the fresh thread.

Reviewers may read relevant source, existing tests, and history. They do not edit, execute verification, post, or delegate. Return drafts and coverage under the common finding contract, reporting distinct out-of-axis concerns to Main. The packet-only auditor instead receives full instruction contents under [Packet Audit Protocol](references/packet-audit.md).

## Output

Give the calling workflow the reviewed scope and `review_status: validated` when Main has checked the evidence, required independent checks and audits are complete, and no material audit challenge remains. Otherwise use `review_status: unresolved` and distinguish individually validated findings from open questions.

Main [explains the findings and checks the final answer](references/finding-contract.md#explain-findings-for-the-recipient) against the evidence.

Keep routine checks, command lists, reviewer selection, and workflow status internal. Disclose any requested independent check that could not be completed. Explain other gaps, audit results, or disagreements where they affect a finding or the recommendation.
