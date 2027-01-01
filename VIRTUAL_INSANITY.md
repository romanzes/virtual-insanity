# Virtual Insanity

Give this guide to an AI agent working in a 3D game's project. It covers
games with native VR and games normally played on a flat screen.

## The playtest loop

1. The developer describes a scene, level, or change to the game.
2. Implement the request and deploy a VR test build to the developer's
   chosen setup. Follow the planning steps below before adding VR.
3. The developer puts on the headset and plays.
4. At any point during play, the developer can freeze the game and inspect
   the scene from inside the headset.
5. The developer points at something and records a comment about it. They
   can leave several comments while frozen, resume play, and freeze again
   as often as needed in one session.
6. After the session, the developer can ask you to review and address the
   latest feedback. Apply the changes, verify them, deploy a new test build,
   and return to step 3. If satisfied, the developer can go straight to
   step 1 with a new request.

## Plan the VR test build

Inspect the project first. Identify its camera, input actions, simulation
and pause systems, existing VR support, and build process. Identify the
developer's headset, runtime, available input devices, and how the game
will reach the headset. Account for both standalone and host-rendered
setups. Ask only for missing information that affects the plan.

**If the game already supports VR**, reuse its tracking, camera, locomotion,
and input conventions. Check whether the developer can enter inspection
during play without losing access to a game action.

**If the game lacks VR**, offer the developer feasible options before
implementing VR. Explain how each option affects what they can test.
Recommend a combination for their game and wait for their choice unless
they have already specified it. Reuse the decision on later builds unless
the requirements change.

| Decision | Options and tradeoffs to discuss |
| --- | --- |
| Viewpoint | First person can help assess scale and sightlines but may change a third-person game's framing. An external viewpoint lets the developer observe the character and scene from outside. A large virtual screen can preserve the original camera, interface, and composition. |
| Controls | Compare the game's actions and simultaneous inputs with the available VR controls. Consider a gamepad, physical keyboard, virtual keyboard, tracked gestures, simplified mappings, or a combination. Identify any actions that would be lost. Reserve a reachable freeze and resume command. |
| Movement comfort | Review rapid camera motion, forced turns, and acceleration. Offer alternatives such as a stable external viewpoint, a virtual screen, or teleportation. Explain which alternatives change movement mechanics or obscure issues in the original game. |

For example, a developer testing a fast third-person platformer might
choose a virtual screen and their usual gamepad to evaluate jump timing.
The same developer might choose an external view for inspecting how the
character fits through gaps. Keep the feedback tools usable in either view.

### Decide how to show cutscenes

Check for cutscenes and scripted camera sequences, including in games
with native VR. **If present, ask the developer how they want to view
them before implementing that part of the build.** A separate observer
can see the actors move but miss a camera pan that reveals a clue.

- To test framing, cuts, and timing, show the original camera feed on a
  stable virtual screen during the sequence.
- To inspect staging, keep the external view. Offer an inset of the
  original camera feed so the developer can compare the two views.
- For an immersive adaptation, agree on where to place the viewer for
  each shot. Preserve head tracking and avoid forcing the headset through
  the original camera's turns and acceleration.

Agree on how to enter and leave the sequence. When recording feedback,
include the sequence, playback time, and which view the developer used.

### Place 2D interface elements in VR

Inventory the game's 2D UI and identify what each element refers to.
Preserve that relationship in every view the developer will use.

- **Object hints and labels.** In a 3D view, anchor each hint to its
  subject in world space. For example, place “Pick up key” beside the
  key at its depth. If the original game calculates pixel coordinates
  from the game camera, use the underlying object or world position
  instead. A separate floating overlay can point to the wrong item as
  soon as the viewer moves.
- **Menus and global status.** Choose a readable position for information
  without a world target, such as a pause menu or score. Keep it reachable
  without covering the scene or interfering with inspection controls.
- **Virtual screens and camera insets.** Keep the original UI aligned with
  its camera image. When switching to a 3D view, reattach contextual hints
  to their subjects and hide any duplicate overlays.

When frozen, keep the hint attached to the frozen target. Allow its
orientation to follow the viewer for readability without moving the target.

## Build the inspection tools

Keep these tools in a dedicated test configuration. Preserve ordinary
gameplay, controls, and release builds. Make the test build recognizable
and tell the developer how to launch it, freeze, point, record, resume,
and finish a session using their actual devices.

### Freeze and inspect

- Freeze the visible gameplay state at the moment of the request. Check
  physics, AI, animations, timers, scripted camera motion, and effects that
  could move or erase the subject of a comment.
- Keep headset tracking, rendering, inspection controls, and feedback
  capture responsive. Let the developer look around and examine the
  frozen scene without moving the player or triggering gameplay actions.
- If the simulation cannot pause locally, as in a shared online world,
  propose a private test instance or a captured scene for inspection.
  Explain how resuming would work before choosing a fallback.
- On resume, restore the prior gameplay state and input routing. Avoid
  time jumps and accidental actions from controls held during inspection.

### Point and record

- Show what the pointer will select. Support objects and locations such as
  an empty patch of floor where the developer wants to add something.
  For a virtual screen, map the pointer through the displayed game view
  so the feedback identifies the subject within the game.
- Bind the comment to the target at selection time. Give the developer
  a way to record their opinion in the headset, confirm it was saved,
  or cancel it. Choose a capture method suited to the setup, such as a
  voice note or text. Make recording status visible.
- Allow additional comments on the same or different targets. Preserve
  earlier comments across freeze and resume cycles. Positive observations,
  questions, and proposed changes are all useful feedback.

### Make the session available to the agent

Use a durable session record accessible from the developer's work environment.
For a standalone device, provide automatic local Wi-Fi synchronization
when the platform permits it. A host-rendered build can write directly to
the development computer. Verify retrieval before replacing a build that
might erase feedback.

### Synchronize on the local network

- Pair the test device and development computer through a trusted setup
  step. Use authenticated, encrypted transfers. Keep credentials out of
  source control, distributable builds, and logs. Avoid cloud services and
  wireless device debugging. Limit access to completed feedback sessions.
- Choose which side initiates the transfer based on network restrictions
  and device capabilities. Start synchronization automatically when a
  session ends or when the paired devices reconnect. Document which
  processes must stay open and any network permissions required.
- Save locally first. Transfer the session record with all its attachments.
  Validate them before making the session available for review. Acknowledge
  receipt to the developer. Distinguish locally saved, waiting, and synced.
- Preserve originals during outages. Retry incomplete transfers, skip
  duplicates, and protect existing copies against conflicting content.
  Provide a manual transfer option when wireless synchronization is
  unavailable. Tell the developer when only a cached copy is available.

### Preserve the context of each comment

Keep enough context to resolve a comment after play ends. Include the game
and build, session identity and order, scene or level, comment content, and
target. Prefer stable object identifiers where available. Include the hit
position and viewing context when useful. A comment like “move this a little
to the left” should still make sense once the camera has moved.

## Review the latest feedback

When asked, identify the most recent completed session for this game.
Check its build against the current project. If the session is empty,
missing, or inaccessible, say so instead of silently using older feedback.

Review all comments together. Preserve things the developer liked and flag
conflicting instructions or targets you cannot identify. Ask about
consequential ambiguity before acting on it.

When asked to address feedback, implement and verify each independent
request. In projects that use version control, **make one commit per
feedback item by default**. Include its tests and documentation so the
developer can review or revert the change independently. Combine items
when they describe one fix or depend on each other to work correctly.
For example, two reports of the same input conflict can share a commit,
while two unrelated changes to the same scene should normally be separate.

Match each addressed item to its commit in the report, briefly explain any
grouping, and identify unresolved feedback. Deploy the combined result as
the next VR test build. Keep earlier feedback distinguishable from new
sessions.

## Verify the integration

Run a complete playtest using the chosen viewpoint and input scheme.

1. Play normally, then freeze during visible motion. Confirm the subject
   stays still while head tracking and inspection remain responsive.
2. Point at two different targets and save distinct comments. Cancel a
   third. Resume, play, freeze again, and save another comment.
3. End the session. From the agent's work environment, retrieve the three
   saved comments and identify their intended targets. Verify that a newer
   session can be distinguished from this one.
4. With the cable disconnected, finish a session while the computer is
   offline, reconnect, and verify that every attachment arrives once.
   Confirm that an unpaired client cannot read the feedback.
5. Apply a requested change, redeploy, and check it in the headset. Verify
   the ordinary build still behaves as intended.

For games with cutscenes, test a camera-driven reveal. Verify that the
chosen view conveys the intended action, freezing and resuming preserve
the shot and timing, and ending or skipping restores gameplay controls
and viewpoint.

For contextual UI, move your head sideways, approach the item, and switch
between the available views. Check that the hint stays beside the correct
item, remains readable in both eyes, and appears and disappears under the
intended gameplay conditions. Repeat while inspecting a frozen scene.

Report which checks ran on hardware, which were simulated, and anything
the developer still needs to confirm.
