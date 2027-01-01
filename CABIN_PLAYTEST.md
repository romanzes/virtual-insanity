# Cabin Playtest

Cabin demonstrates [Virtual Insanity](VIRTUAL_INSANITY.md) in a native VR
game. **Cabin Playtest** is a separate debug app. The ordinary **Alpenglow**
app retains its original controls and does not need microphone access.

## Leave feedback

1. Open **Cabin Playtest** under Unknown Sources. Teleport with either
   trigger as usual. Press **A** for right-handed inspection or **X** for
   left-handed inspection. The game freezes and the chosen hand points.
2. Look around, aim at a surface, and check its name. Squeeze and release
   the trigger to pin that spot. The selection stays fixed as you turn.
3. Use the pointer and trigger to type on the keyboard or choose **Voice**.
   If asked, allow microphone access, then select **Voice** again. Speak
   only when the recording indicator is visible. Choose **Stop** to finish
   recording. A recording lasts up to 60 seconds. Text works without a mic.
4. Choose **Save** to keep the note or **Cancel** to discard it. While
   editing, **A / X** recenters the keyboard and **B / Y** on the active
   hand discards the draft.
5. Add more notes or press **A / X** to resume. Freezing again continues
   the same session. **While frozen with the keyboard closed, hold B on
   the right or Y on the left pointing hand for 1.25 seconds**. Wait for
   “Synced to PC” before quitting. “Session complete” means the session is
   saved locally even if the computer is unavailable.
6. Ask the agent to review and address the latest Cabin feedback. No cable
   is needed once paired. The next freeze starts a new session.

## Local Wi-Fi synchronization

Keep both devices on a LAN that permits communication between clients.
Cabin Playtest must be running and the headset awake for live transfer.
The PC initiates TLS connections to the paired headset on TCP port 39741.
The app serves completed sessions, including older ones, only after client
authentication. It retains the originals. No incoming PC firewall rule
or wireless debugging is needed.

From the project root, use Python 3.11 or newer.

- **Pair once.** Install the playtest APK, connect the headset with USB
  debugging authorized, and run `python tools/wifi_sync.py pair`. Restart
  Cabin Playtest. Pairing uses OpenSSL 3 or newer and stores a private
  pairing configuration under `.godot/cabin-sync/` and in the app's private
  files. Pair again after a reinstall that clears data, loss of the PC
  configuration, or certificate expiry after one year.
- **Automatic transfer.** Run `python tools/wifi_sync.py watch` on the PC.
  The monitor checks every few seconds and retries after disconnection.
  Start it again after a PC restart. Run `python tools/wifi_sync.py status`
  for the last timestamped result or `python tools/wifi_sync.py stop` to stop.
- **Manual refresh.** Run `python tools/wifi_sync.py once` with the app open.
  If the headset's address changes, restart Cabin Playtest and supply
  `--address <new-LAN-IP>` to the monitor or refresh command. Pair again
  to persist a new address. Keep the PC pairing file private.

## Retrieve and interpret a session

Run `python tools/latest_feedback.py` from the project root. It tries Wi-Fi
first and labels an offline PC copy as potentially stale. To bypass Wi-Fi,
run `python tools/latest_feedback.py --usb` using authorized USB debugging.
USB mode uses the project's ADB or the one on PATH and also reports
unfinished sessions. Copies go into `feedback/<session-id>/`. An empty completed
session is a valid result. An interrupted session is still in the app's
`files/feedback` directory and can be recovered separately. Check before
uninstalling or clearing data. The files contain private feedback and are
excluded from Git and Godot imports.

Read `session.json` and any referenced WAV files together. Each note includes
a part name, hit point, pointer origin, eye position, forward and right axes,
and selection time. Coordinates are Godot world metres. Use the axes at
selection time for relative directions. The face number only identifies a
triangle in that build. Use the part name and position to find the relevant
geometry in `room.gd` after edits. If a name covers several items, the hit
point distinguishes them. Match the build to the APK version before editing.

## Run or rebuild

- For desktop text testing, open `playtest/playtest.tscn` and run the current
  scene with XR disabled. Press **F** to freeze or resume, right-drag to look,
  click to select, type, and press **Enter** to save or **Esc** to discard.
  Press **End** while frozen to finish. Pass `--local <feedback-directory>`
  to the retrieval script using the desktop Godot user data folder's
  `feedback` subfolder.
- Run the controller regression test with
  `godot_console --headless --xr-mode off --script tests/playtest.gd --quit-after 150`.
  Check for the PASS message. This uses a simulated controller and game timer.
- On the configured Windows workstation, run `./tools/build-playtest.ps1`.
  It uses the local, untracked `.godot/quest` Android setup and its
  `rebuild.ps1`. The output is `builds/Cabin-Playtest.apk`. After retrieving
  feedback, use `adb -d install -r builds/Cabin-Playtest.apk` to update it
  with the same signing key. Keep the original debug keystore.
- To reproduce the configuration elsewhere, use the standard Godot 4.8
  Android Gradle template and OpenXR Vendors 5.2.1 in a GDScript-only copy
  of Cabin. Include the action map and playtest folder. Set the main scene
  to `res://playtest/playtest.tscn`, set a unique application version, enable
  audio input, RECORD_AUDIO and INTERNET, and export a debuggable ARM64 build of
  `org.virtualinsanity.playtest`. This Quest 1 uses the Compatibility renderer,
  Android API 29 minimum, OpenXR and the Meta plugin. List only `quest` in
  the supported devices manifest. Newer device names crash this runtime.
