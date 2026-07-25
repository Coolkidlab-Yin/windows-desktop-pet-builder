# Architecture and physics

## Recommended components

```text
Program
├── single-instance mutex
├── argument parsing and self-tests
├── asset catalog
└── WPF application
    ├── transparent PetWindow
    ├── idle head/body/eye layers
    ├── complete full-body music-nod layer
    ├── pose or frame layer
    ├── state machine
    ├── high-resolution animation clock
    ├── BallWindow or in-window ball layer
    ├── settings persistence
    └── system tray and error log
```

Use a transparent, borderless WPF window with no taskbar entry. Keep hit testing available across the intended drag surface.

## State machine

Recommended states:

```text
Idle
Dragging
Walking
Running
Sitting
Jumping
Sleeping
Cuddling
FetchWindup
FetchFlight
FetchLanding
FetchChase
FetchPickup
FetchReturn
FetchDrop
```

Reject conflicting actions while dragging or fetching. Close child ball windows during shutdown and error recovery.

## Frame timing

Use `Stopwatch`, `CompositionTarget.Rendering`, or a render-priority timer. Compute:

```text
deltaTime = currentTimestamp - previousTimestamp
deltaTime = clamp(deltaTime, minimumStep, maximumStep)
```

Never encode speed as pixels per frame.

## Steering

```text
toTarget = target - position
distance = length(toTarget)
direction = normalize(toTarget)
desiredSpeed = maxSpeed * arrivalCurve(distance / arrivalRadius)
desiredVelocity = direction * desiredSpeed
velocity = approach(velocity, desiredVelocity, acceleration * deltaTime)
position += velocity * deltaTime
```

Use a slower return speed when carrying a ball. Update the facing sign from actual horizontal velocity. Inspect the source image to determine which sign means left or right.

## Gait

Advance phase from speed:

```text
speedRatio = clamp(speed / maxSpeed, 0, 1)
strideFrequency = idleFrequency + speedRatio * frequencyRange
stridePhase += strideFrequency * deltaTime
```

Select frames from normalized phase. Blend or transform between frames only after anchors are aligned.

## Ball flight

With screen Y increasing downward:

```text
x(t) = startX + velocityX * t
y(t) = startY + velocityY * t + 0.5 * gravity * t²
```

To land at a chosen target after duration `T`:

```text
velocityX = (targetX - startX) / T
velocityY = (targetY - startY - 0.5 * gravity * T²) / T
```

After impact, reduce vertical velocity by restitution and horizontal velocity by friction. Stop when bounce height and speed fall below visible thresholds.

During pickup, interpolate the ball from its resting point to the mouth anchor with an ease-in-out curve. During return, update the ball from the mouth anchor every frame. During drop, use a short gravity fall and close the ball only after ground contact.

## Head and eyes

Put head art and eye overlays under equivalent transforms. Use a neck pivot for rotation.

```text
headAngle += (targetAngle - headAngle) * smoothing
headX += (targetX - headX) * smoothing
headY += (targetY - headY) * smoothing
```

Clamp angle and pupil travel. Reset transforms when leaving or entering idle.

## Independent drum-reactive nod mode

Treat mouse gaze and music nodding as separate visual modes:

```text
mouse mode:
  idle body + transformable head + eye overlays

music mode:
  complete full-body rest frame + complete full-body nod frames
```

When music mode is enabled:

- Reset head rotation and translation to zero.
- Stop updating cursor-driven head and pupil targets.
- Hide separate head and eye overlays.
- Keep the rebound frame as the stable full-body rest pose.
- Switch only among complete full-body frames when a kick is detected.
- Enter from idle, or cancel the current long action before taking visual ownership.
- Pause autonomous and fetch starts; dragging may move the window without changing the pose.

When disabled, restore the idle body, head, eye overlays, and cursor tracking.

Expose the mode through a context-menu or tray toggle. Rest on `rebound`; on a valid hit play `up → down-1 → down-2 → down-3 → rebound` without restarting an active cycle. Keep `up` close to `rebound` so the anticipation frame does not create a reverse jump.

Capture Windows loopback audio, not the microphone. Default “drum reactive” to low-frequency kick hits; ask before adding snare or hi-hat detection.

A practical 48 kHz starting configuration is:

- 1024-sample analysis window with a 256- or 512-sample hop.
- 38–190 Hz energy band.
- Adaptive median or exponential baseline covering roughly 1–2 seconds.
- Trigger near 1.8× recent energy plus a positive attack/flux gate.
- Refractory interval around 120–160 ms.

Tune these values against deterministic fixtures instead of hard-coding them as universal truths. Target under 120 ms visual response, at least 80% recall on a labeled kick fixture, and no more than one false nod per 30 seconds of sustained non-kick control. Do not store audio. Continuous bass, vocals, and melody should not trigger the nod by themselves. If loopback capture is unavailable or the output device changes, keep the pet responsive, stop analysis safely, and report the audio status without falling back to the microphone.

## Windows security

Prefer a PowerShell `Add-Type` launcher for unsigned local projects. Provide a signed executable for public binary distribution.

Do not instruct users to disable Smart App Control or antivirus protections.
