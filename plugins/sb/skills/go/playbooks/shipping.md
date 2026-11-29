# PR delivery

Establish the requested end state for the named changes: open a PR, prepare a verified stack for handoff, or land it. Use repository conventions for the branch, PR description and merge method. Use [Technical Writing](../../technical-writing/SKILL.md) for the description. Give the authorized Git and forge operations to the branch's writer.

Independent changes can have separate owners and branches. Stack a change on its prerequisite when it needs that code. Record each PR's base, current head, owner and verification. Use the selected code or review workflow to establish the actual gates. A request to prepare or verify a stack ends with its evidence and open issues. On a monitoring request follow [PR monitoring](babysit.md).

For an authorized merge:

1. Check the exact head, destination, required CI and evidence for the behavior that will land. Recheck anything invalidated by a different head, base or dependency. An unchanged patch ID after a rebase can help identify carried changes, but the new base can change their behavior.
2. Land dependent PRs bottom-up. Stop at the first unverified dependency. Re-read the forge state and merged base after each operation; a queued merge can still be pending.
3. After the parent lands, verify the child's target and merge result. Have its owner restack only if necessary and authorized, protecting any remote changes by checking the expected head. Run the affected checks on the new result.
4. On GitHub the [PR watcher](../scripts/watch-pr/watch-pr) supports `--queued-stack` with `--stack-prs` in bottom-to-top order. Keep the same list when resuming. End at the authorized set and report what actually landed.
