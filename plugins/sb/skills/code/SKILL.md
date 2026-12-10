---
name: code
description: Plan, implement, and verify changes to product code, executable tooling, configuration, or agent workflows.
---

# Code Changes

Route executable changes, including operational agent instructions. Use the relevant skill directly for prose, explanations, diagrams, and standalone visual artifacts; rendering code alone does not make an artifact a product change. Route only the executable portion of mixed requests.

Read applicable local instructions, relevant code, callers, and nearby verification. Use [Planning and Resuming](references/planning.md) to establish the outcome, scope, and completion check. Read the [Shared Principles](../../principles/index.md) relevant to the actual change. For a planning-only request, return the plan.

When a request prescribes implementation steps, first identify the outcome those steps are meant to achieve and which technical choices the user requires. Check the proposal against current behavior. If a consequential assumption about the goal remains, describe the difference with a concrete example and ask which outcome the user wants before building on it. When the intent is clear, proceed within the stated constraints.

## Investigate the change

For a bug, use [Root-Cause Repair](../principle-root-cause-repair/SKILL.md) to trace the failing path and identify its owner. Inspect callers before choosing between a local repair and a change to a shared API. If both remain viable and would affect other callers differently, run [Arena](../arena/SKILL.md) with the incident and caller contracts. Use the same comparison when other viable designs differ materially in caller obligations or implementation cost.

If cause, ownership, or intended behavior is unclear, investigate the specific uncertainty before editing. For changes to authentication, authorization, privacy, or other security boundaries, trace who can access the affected data or operation. For stored-data changes, external compatibility, or production configuration and rollout, verify the relevant failure and recovery paths. For an expensive-to-reverse decision, [review the plan](../review/SKILL.md) before implementation. An explicit request for thorough or full-path work calls for checking the relevant paths end to end.

For an explicitly disposable experiment, state the question, run the smallest reversible experiment that answers it, and report the observation and omitted checks. Use one writer and keep its effects within the grant. If the result will be kept or shipped, apply the implementation and verification requirements below.

When a change looks large or grows during implementation, reconsider it from the original need before extending the diff. What would remain unsolved if we kept the current behavior? Could a smaller change satisfy the same constraints? Narrow the work if it can. If the broader change is necessary, name the case the smaller approach misses and weigh its benefit against the implementation and maintenance cost. Bring that tradeoff to the user when it calls the agreed scope or outcome into question.

## Ownership and Conditional References

When writing code comments, apply [Code comments](../implement/SKILL.md#code-comments).

Main owns the user conversation, authority, and coordination. Work directly when the target and completion check are clear. Use [Analyze](../analyze/SKILL.md) for a separate investigation question, [Architecture Plan](../architecture-plan/SKILL.md) for a design question, or [Swarm](../swarm/SKILL.md) for independent investigation slices. Use [Decision Dialogue](references/decision-dialogue.md) only for consequential choices that evidence and reasonable defaults cannot settle.

Main or one designated [writer](../../roles.md) implements the change and follows [Implement](../implement/SKILL.md#verification) for verification. Check the requested behavior at its entry point and run required project checks. For a mechanical sweep, check for missed occurrences. Invoke [Review](../review/SKILL.md) when requested, when a caller or ownership contract changes, or when correctness or operational risk needs an independent check. Supply the changed artifact, the question, and the evidence. Keep the same writer through fixes and use fresh threads for independent review.

Use [How](../how/SKILL.md) for requested runtime explanations, [Why](../why/SKILL.md) for historical rationale, [Blast Radius](../blast-radius/SKILL.md) for safety assumptions beyond the diff, and [Hillclimb](../hillclimb/SKILL.md) for explicit sustained optimization. Pass disputed behavior claims and existing checks to [Review](../review/SKILL.md) for verification.

Use [Benchmark Checklist](../benchmark-checklist/SKILL.md) before reporting or acting on a measured performance comparison. This capability does not add benchmark runs to unrelated changes.

When reading, writing, or reviewing `.ts` or `.tsx` files, apply [TypeScript Best Practices](../typescript-best-practices/SKILL.md). It owns language-specific guidance and links to the existing principles for domain types, trust boundaries, and caller contracts.

## Reporting

Lead the final response with the outcome. Explain consequential choices in the user's language through evidence and principles actually read and applied, so the reader can assess the intent and reasoning: why this responsibility belongs here, why these parts belong together, or what concrete tradeoff favored the approach. Use the reasons that shaped the work rather than a fixed reporting template; caller benefits and alternatives matter when relevant. Reconcile the explanation with the final diff before claiming completion. One sentence can suffice for a routine correction.

Before claiming completion, apply [Completion Evidence](../principle-completion-evidence/SKILL.md). Explain what behavior was verified, under which conditions, with what observed outcome, and what remains unverified. Commands and test counts are supporting detail when useful. Keep exact verification in handoffs. State material tradeoffs and uncertainty. Include workflow mechanics only when they explain a decision or are requested. Commit or publish only with authorization.
