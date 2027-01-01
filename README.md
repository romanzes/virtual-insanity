# Virtual Insanity

**Play your 3D game in VR, freeze the action, and point at what you want your AI coding agent to change.**

Imagine looking around a room and saying, “Move this a little to the left.” Virtual Insanity pairs your comment with the object or spot you pointed at, your viewing direction, and the build you tested. Your agent can tell what “this” and “left” meant after you’ve taken off the headset.

![Cabin frozen during inspection, with a controller ray pointing at the Monstera on the windowsill](docs/cabin-inspection.png)

*Cabin Playtest in Godot, shown with a simulated VR controller. The Monstera itself came from a voice note left on the empty windowsill.*

## Bring it to your game

**You only need one file to get started.** Download [VIRTUAL_INSANITY.md](VIRTUAL_INSANITY.md). It’s a self-contained guide for an AI coding agent. The agent builds the playtest tools inside your project, using your engine, controls, and deployment setup. You can use it with a game that already supports VR or one designed for a flat screen.

1. Save the raw Markdown file in your game’s project root. You can also attach it directly to your agent’s chat.
2. Open **your game project** in a coding agent that can inspect and edit its source. You can leave the rest of this repository here.
3. Replace the bracketed details and send this prompt.

```text
Read VIRTUAL_INSANITY.md and plan an integration for this game.
My headset is [model]. I use [controllers or other input devices].
The first thing I want to test is [scene, level, or mechanic].

Inspect the project and explain what my setup supports. Recommend a
viewpoint, controls, a comfortable way to move, and a deployment method.
If there are cutscenes, ask me how I want to view them in VR.
Check where each 2D interface element belongs, especially hints tied
to objects in the scene.
Explain what I might miss when testing this way. Ask me about any open
choices before you change the project.

Once we agree, implement and deploy a separate VR playtest build.
Keep the ordinary game and release build working as before. Walk me
through leaving a note and verify that you can retrieve it.
```

You’ll need a headset and a way to run the test build, either on the headset itself or through a connected computer. The exact tools and permissions depend on the platform. The guide is engine- and headset-independent. **Cabin is the working example**, built with Godot 4.8 and tested on the original Oculus Quest.

### What if my game doesn’t use VR?

Choose the setup that lets you test the part of the game you care about. For example, the same third-person game might benefit from three different views.

| What you want to test | A view to consider | What to watch for |
| --- | --- | --- |
| How tall a doorway feels | First person at player scale | You lose the usual view of the character. |
| Whether the character clips through the doorway | An external view of the scene | You may see obstacles the regular camera hides. |
| Whether the jump through the doorway feels right | The original game on a large virtual screen | This preserves framing and timing but offers fewer depth cues. |

You can keep a gamepad or keyboard, use tracked controllers or gestures, or simplify the controls for the test. Reserve a way to freeze and resume. If rapid camera movement is uncomfortable, consider a stable viewpoint or teleportation and decide whether that changes what you’re trying to measure.

### How should cutscenes work?

An outside observer can miss a reveal that depends on a camera move. If your game has cutscenes, your agent should ask what you want to test. You might watch the original shot on a virtual screen, compare it with the external view using an inset, or choose an immersive viewpoint for each shot.

### Where does the 2D interface go?

In a 3D view, a “Pick up key” hint should stay beside the key as you move your head. A pause menu can have its own panel. If you’re watching the game on a virtual screen, hints should stay aligned with the items in that picture.

## Run a playtest

1. **Play** until you see something worth commenting on.
2. **Freeze** the action. Look around while the scene stays still.
3. **Point** at an object or an empty spot. Save a voice or text note. Leave as many notes as you like, then resume playing.
4. **Finish the session.** Check that it reached your development computer. Standalone builds can sync over local Wi-Fi while the headset is awake. If the computer is offline, keep the session on the headset until transfer succeeds.
5. **Ask your agent to review it.** If you want to check its interpretation first, use the first prompt below. Otherwise, go straight to the second.

> Review my latest completed Virtual Insanity session. Tell me which build I tested, what I pointed at, and what you understood from each note. Flag anything ambiguous. Don’t edit the game yet.

> Address my latest Virtual Insanity feedback. Verify each change, make a separate commit for each independent request, and deploy the updated playtest build. Tell me what still needs my input.

## Try Cabin without a headset

The included **Cabin** demo has a regular game scene and a separate **Cabin Playtest** scene. To try the feedback loop on a desktop, clone this repository and run the following command from its root with Godot 4.8 .NET on your path. Substitute your Godot executable name if needed.

```sh
godot --xr-mode off res://playtest/playtest.tscn
```

Press **F** to freeze, right-drag to look around, then click the plant. Type a note and press **Enter** to save it or **Esc** to discard it. Press **F** to resume. Freeze again and press **End** to finish the session.

For headset controls, microphone access, local Wi-Fi pairing, USB fallback, and Android build details, see the [Cabin Playtest guide](CABIN_PLAYTEST.md). Keep recordings, session data, and pairing credentials out of version control.
