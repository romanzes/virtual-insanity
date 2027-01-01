# Virtual Insanity

## Project purpose

The primary deliverable is [Virtual Insanity](VIRTUAL_INSANITY.md), a reusable
set of instructions that developers can give to an AI agent working on a 3D
game. Keep that guide self-contained, independent of any agent product,
game engine, headset, or deployment method.

Virtual Insanity lets a developer play a special VR test build, freeze the
game, inspect the scene, and record multiple comments by pointing at what
they mean. On request, the agent reviews the latest session, addresses the
feedback, and deploys a revised build for another playtest.

Support games with and without native VR. Before adding VR to a non-VR game,
present feasible choices for viewpoint, controls, and movement comfort and
let the developer choose. Preserve the game's ordinary release build.

## Demos

**Cabin** is the first demo and represents a game with native VR. Its Godot
scene is `cabin.tscn`, with room
geometry in `room.gd` and viewing and teleportation controls in `viewer.gd`.
The VR setup, Quest 1 support, furniture, and teleportation are currently
Cabin details. Additional demos may use different environments or controls.

## Deciding what a request changes

For each request, consider whether a developer integrating Virtual Insanity
into a different game would need their agent to apply the change. Use the user's
wording, the feature requirements established so far, and the conversation
context to decide the scope.

- **Demo only.** Change the requested demo or demos. For example, moving
  Cabin's sofa or changing its teleport marker affects Cabin alone. Even a
  change requested for every demo can be specific to the examples.
- **Virtual Insanity.** When the user defines or changes the feature's
  behavior or integration requirements, update `VIRTUAL_INSANITY.md`.
  A working implementation in Cabin alone is insufficient.
- **Both.** When a feature change affects behavior demonstrated in a demo,
  update the instructions and the affected demo together. Verify that the
  demo illustrates the documented behavior. Leave unrelated demos alone.

If the intent is clear, proceed without asking the user to label the request.
If two plausible interpretations would give developers different integration
instructions, ask a focused question before generalizing a demo detail.

## Writing reusable instructions

Describe what the agent should inspect, implement, and verify in the developer's
game. Distinguish required behavior from choices that depend on the host
game. Use demo-specific paths, scene nodes, hardware, and input bindings
only as labeled examples unless the user makes them requirements.

When reporting changes, identify which reusable instructions and which
demos were affected, along with what was verified.

## Committing feedback changes

Default to one commit per independent feedback item across all demos and
the reusable guide. Include the tests and documentation for that item in
the same commit. Combine items when they describe the same fix or when
separating them would leave a broken intermediate state. Sharing a session
or source file alone is insufficient reason to combine changes.

Report which items each commit addresses and briefly explain any grouping.
Keep private recordings and session files out of version control.

## Working with Cabin feedback

Read [Cabin Playtest](CABIN_PLAYTEST.md) for controls, build, and retrieval.
When the developer asks for the latest Cabin feedback, run
`python tools/latest_feedback.py` to refresh over Wi-Fi. If the headset
is unavailable, distinguish the last PC copy from verified current feedback.
Use `--usb` for a connected fallback. Review the reported session, including
any attached voice notes. Identify the build and
distinguish incomplete sessions. Do not infer comments from filenames or
send recordings to an external service without permission. If feedback
concerns inspection or recording itself, apply the scope rules above.
