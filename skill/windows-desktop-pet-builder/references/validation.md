# Validation checklist

## Automated tests

### Self-test

Validate:

- Required sprites exist.
- Images decode and have positive dimensions.
- Required settings are finite and within safe bounds.
- Output and log directories are writable.

Expected command:

```powershell
.\Start-DesktopPet.ps1 --self-test
```

Expected exit code: `0`.

### Render test

Render the visual tree to PNG after layout. Test:

- Center gaze.
- Far-left gaze.
- Far-right gaze.
- Debug background and transparent background.

Reject white eye masks, stale overlays, rectangular alpha artifacts, clipped ears, or detached pupils.

### Fetch test

Add a deterministic `--fetch-test` mode. Start fetch after load, close only after the ball is dropped, and use a timeout that returns a nonzero exit code.

Record:

- Total sequence duration.
- Successful traversal of all fetch states.
- Ball child window created and closed.
- Main process still responsive after the normal launch.

### Music-mode test

Use a deterministic drum test and a non-kick control tone.

- Enable independent music-nod mode and wait on the full-body rest frame.
- Confirm the mode was enabled through the context-menu or tray toggle.
- Confirm autonomous and fetch actions cannot start while music mode owns the visual state.
- Move the cursor to the far left and far right; head angle and eye position must remain unchanged.
- Play the drum test and record the desktop at 60 FPS.
- Verify frame order: up, down-1, down-2, down-3, rebound.
- Reject any runtime head/body overlap, blurred neck band, white eye residue, foot-baseline jump, or whole-body scale pop.
- Run `--music-test` and record detected hits, missed labeled kicks, false triggers, and median/p95 response latency.
- Target at least 80% labeled-kick recall, no more than one false nod per 30 seconds of sustained non-kick control, and p95 visual response below 120 ms.
- Confirm loopback failure or output-device change never falls back to the microphone and never freezes the pet.
- Disable music mode and confirm cursor-driven head and eye tracking returns.

## Visual acceptance

- The face matches the approved identity sheet.
- The head pivot stays attached to the neck.
- Eye overlays rotate and translate with the head.
- Walking and running show actual leg-pose changes.
- The nose faces the movement direction.
- Start and stop use acceleration instead of instantaneous speed.
- The ball follows a parabola, bounces with decay, and remains at the mouth during return.
- The pet stays within the virtual desktop bounds.
- Scale changes do not clip the head or feet.
- Music nod frames use one stable body scale and foot baseline.
- Switching into music mode never starts from a cursor-tilted head.

## Interaction acceptance

- Dragging does not accidentally trigger a click action.
- Single click and double click remain distinguishable.
- Context menu actions work while the window is topmost.
- Autonomy can be paused and resumes with a new schedule.
- Settings persist across a clean restart.
- Tray icon and child windows close on exit.

## Handoff evidence

Report exact commands, exit codes, measured durations, process ID, responsiveness, and absolute paths. Distinguish automated evidence from visual approval.
