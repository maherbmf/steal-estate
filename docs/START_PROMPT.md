# Prompt for a new Claude session (start the prototype)

Start a new Claude Code session with the repository `maherbmf/steal-estate` attached, choose the Sonnet model, and paste everything below the line.

---

You are building the Steal Estate prototype. The repository `maherbmf/steal-estate` is attached to this session.

1. Read `CLAUDE_BUILD_SPEC.md` completely, then `docs/PROTOTYPE_PLAN.md` completely. The plan is your work order. The spec is the source of truth for rules and numbers. If `PLAN.md` already exists, continue from its first unchecked task instead of starting over.
2. Set up your tools first, as in plan section 3: Godot 4.8 stable and its export templates (direct GitHub release download URLs work here), Python packages, and GodotSteam after checking its current docs. Write `tools/setup/cloud_setup.sh` so every later session can repeat it.
3. Then build milestone by milestone (plan section 5): M0 (tasks 0.1 and 0.2), then M1 (movement and the F1 tuning panel), since M1 does not need the humans until it is ready to test. For every task: build it, verify it yourself with the automated checks in plan section 6, write its human test card, commit with the spec's message format, and push.
4. You are allowed to commit and push directly to `main` in this repository after each task whose checks pass. Never push failing work to `main`; use a `wip/<task>` branch for that. Do not open pull requests unless I ask.
5. When M1 is done (or the session is running out), stop and hand over CP0 and CP1 together: the humans install the tools on two Windows PCs, open the project, and rate the movement feel. Give me the checkpoint message from plan section 9: what is new, the Windows build or export steps, the test cards and a "Your turn" list at the end. Keep it plain: we are not programmers.
6. Be honest about what you could not verify. You cannot test feel, Steam or Windows yourself. Never invent results. If something is blocked, say what in one line and carry on with what is not.
7. Do not put anything about the partners' business arrangements in the repository.
