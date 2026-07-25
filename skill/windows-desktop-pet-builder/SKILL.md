---
name: windows-desktop-pet-builder
description: Build, customize, debug, or package an interactive Windows desktop pet from user-owned photos. Use when Codex needs to create a transparent C#/WPF desktop companion, generate or validate consistent sprite poses, implement drag and mouse-gaze behavior, add frame-rate-independent movement and fetch-ball physics, build an independent drum-reactive full-body nod mode, repair eye-mask or head/body seam artifacts, or guide a user through a complete desktop-pet project.
---

# Windows Desktop Pet Builder

Build a working Windows desktop companion from approved photos and transparent sprites. Complete the implementation and validation instead of stopping at a mockup.

## Required inputs

Resolve these before generating assets:

- Pet or character name.
- Absolute source-photo folder.
- Visual style, defaulting to semi-realistic 2.5D.
- Absolute project output folder.
- Confirmation that the user owns or may use the source images.

Ask only for inputs that cannot be discovered safely. Treat the source-photo folder as read-only.

## Non-negotiable rules

- Never commit source photos, secrets, personal paths, or authentication data.
- Never disable Smart App Control, antivirus, or Windows security controls.
- Use UTF-8 with BOM for `.ps1` and `.psm1` files.
- Use `deltaTime` for velocity, acceleration, gravity, and damping.
- Inspect the actual sprite direction; never infer facing from its filename.
- Keep eye overlays in the same transform hierarchy as the head.
- Avoid solid white blink masks over a photographic eye.
- Use complete full-body frames for large head-angle music animations; do not feather a generated head into a different torso.
- Make mouse-gaze mode and full-body music mode mutually exclusive.
- Verify the running window, not only compilation.

## Workflow

### 1. Inspect the environment

Run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File `
  "<skill-folder>\scripts\check-prerequisites.ps1" `
  -PhotoFolder "<photo-folder>" `
  -RequireLoopbackAudio
```

Include `-RequireLoopbackAudio` when music mode is requested. If the user has a local resource library, inspect it before downloading or recreating tools. Do not execute unknown installers. Use official sources for missing prerequisites.

### 2. Initialize a private project

Run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File `
  "<skill-folder>\scripts\new-desktop-pet-project.ps1" `
  -ProjectPath "<output-folder>" `
  -PetName "<pet-name>"
```

Preserve existing files. Stop if the target folder is non-empty unless the user explicitly requests integration.

### 3. Establish visual identity

Read [asset-spec.md](references/asset-spec.md).

Inventory the photo angles and extract identity constraints: face shape, eye spacing, nose, ears, coat pattern, body proportions, tail, and paws.

Generate a front-and-side identity sheet first. Request visual approval before producing the full pose set. If no image-generation tool is available, produce exact generation prompts and pause only the asset-generation stage.

### 4. Produce animation-ready sprites

Create transparent, consistently anchored PNGs. Prefer:

- Separate idle head and body.
- Complete, same-baseline full-body frames for music nodding.
- At least four walk frames.
- At least six run frames.
- Distinct pickup, carry, and drop poses plus any user-approved custom reactions.

Validate alpha edges and contact points. Do not accept a single translated side image as a run cycle.

For a drum-reactive nod, generate one consistent horizontal sheet in this order:

```text
up → down-1 → down-2 → down-3 → rebound
```

Keep the body, paws, scale, and ground baseline fixed. Only the head pitch and natural neck/chest compression may change. For a transparent or uniform-green sheet, run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File `
  "<skill-folder>\scripts\prepare-nod-sprite-sheet.ps1" `
  -SourcePath "<five-frame-sheet.png>" `
  -IdleReferencePath "<idle-front.png>" `
  -OutputDirectory "<sprites\music-nod>"
```

### 5. Implement the Windows shell

Read [architecture-and-physics.md](references/architecture-and-physics.md).

Default to C# and WPF for a dependency-light Windows build. Implement:

- Transparent, borderless, optional topmost window.
- Drag handling with click-versus-drag threshold.
- Mouse gaze with smoothed head and pupil targets.
- Single-click, double-click, and context-menu actions.
- Configurable scale and autonomous-action interval.
- Context-menu or tray toggle for an independent music-nod mode that disables mouse head transforms while active.
- System tray, settings persistence, single-instance mutex, and error log.
- PowerShell source launcher as the safe default.

Use a state machine. Prevent fetch, drag, or any long action from re-entering another long-action state.

For music mode, keep one complete full-body layer visible at rest and during every nod frame. Hide the separate idle head and eye overlays until music mode is disabled. Enter from idle, or first cancel the current long action cleanly. Pause autonomous and fetch starts while music mode owns the visual state. Dragging may move the whole window but must not change the nod pose.

### 6. Implement animation and physics

Use a high-resolution clock and cap extreme frame gaps.

For movement:

```text
velocity = approach(velocity, desiredVelocity, acceleration * deltaTime)
position += velocity * deltaTime
```

Drive gait phase from real speed. Add acceleration, arrival deceleration, grounded contact, and correct sprite mirroring.

Split fetch into:

```text
windup → flight → damped landing → chase → pickup → carried return → drop
```

Use gravity for ball flight and drop. Keep the ball attached to a defined mouth anchor during return.

### 7. Validate and hand off

Read [validation.md](references/validation.md).

Implement and run:

- `--self-test`
- `--render-test`
- `--fetch-test`
- `--music-test`

Inspect left and right gaze renders for artifacts. Launch the normal application and verify its process remains responsive.

For music mode, move the cursor between both screen extremes before playback and confirm that the head does not tilt. Then play a kick test and inspect a 60 FPS capture for body-size jumps, white eye remnants, seams, and missed frame order. Disable music mode and confirm mouse gaze returns. Default “drum reactive” to low-frequency kick hits; ask before expanding detection to snare or hi-hat. Make `--music-test` report hit count, missed labeled kicks, false triggers, and response latency.

Return:

- Features completed.
- Commands and measured test results.
- Absolute project, launcher, output, and log paths.
- Any visual decision still awaiting approval.

## Bundled resources

- `scripts/check-prerequisites.ps1`: verify Windows, WPF compiler components, Git, and source photos.
- `scripts/new-desktop-pet-project.ps1`: create a privacy-safe starter directory.
- `scripts/prepare-nod-sprite-sheet.ps1`: split, chroma-key, center, scale, and validate five full-body nod frames.
- `references/asset-spec.md`: photo and sprite requirements.
- `references/architecture-and-physics.md`: implementation architecture and formulas.
- `references/validation.md`: automated and visual acceptance criteria.
- `assets/project-brief-template.md`: project brief copied by the scaffold script.
