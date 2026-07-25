# Photo and sprite specification

## Source-photo inventory

Collect 8–20 user-owned photos when possible:

| View | Preferred count | What it establishes |
|---|---:|---|
| Front standing | 2–4 | face, eye spacing, chest, leg length |
| Left side | 2–3 | muzzle, back, tail, proportions |
| Right side | 2–3 | asymmetry and coat markings |
| Sitting | 1–2 | hip, chest, paw placement |
| Lying or sleeping | 1–2 | curled body and tail |
| Expression close-up | 2–4 | eyes, nose, mouth, tongue |

Reject identity decisions based only on filtered, blurry, cropped, or extreme-lens photos.

## Identity lock

Record:

- Face silhouette and muzzle length.
- Eye color, shape, spacing, and catchlight position.
- Nose color and size.
- Ear angle, length, and interior color.
- Coat color, patches, curl, and fur length.
- Torso length, chest width, leg length, and paw size.
- Tail position and volume.

Generate one front-and-side identity sheet. Do not mass-generate actions until the user approves it.

## Sprite contract

Use a fixed canvas and transparent PNG output. Maintain:

- One consistent light direction and color temperature.
- One camera height and lens perspective.
- A fixed ground/contact line.
- A fixed body-center anchor.
- A named head pivot near the neck.
- A named mouth anchor for carried objects.
- No text, borders, shadows baked into rectangles, or background residue.

Minimum filenames:

```text
idle-front.png
idle-head.png
idle-body.png
stand-side.png
walk-01.png ... walk-04.png
run-01.png ... run-06.png
sit-front.png
sleep.png
cuddle.png
pickup-01.png
pickup-02.png
carry-side.png
drop.png
music-nod-up.png
music-nod-down-1.png
music-nod-down-2.png
music-nod-down-3.png
music-nod-rebound.png
```

## Full-body nod contract

Large head-angle changes expose the join when a generated head is composited over a different body. Do not solve this with a wider alpha feather; it creates a soft, unfocused neck band.

Generate the complete dog in every nod frame. Prefer one horizontal five-frame sheet so the model keeps the same torso, legs, paws, scale, and baseline. Require:

- Left-to-right order: up, early down, mid down, deepest down, rebound.
- Identical body width, leg length, paw placement, lighting, and camera.
- Continuous sharp fur from cheeks through neck, chest, torso, and legs.
- No head/body layers, horizontal join, feathered oval, motion blur, text, dividers, or shadow.
- A transparent background or one uniform chroma-key color.

After splitting, center all silhouettes and fit the up frame to the approved idle-front bounds with one common transform. Apply the same transform to every other nod frame. Compare foot baselines and reject a spread greater than 3 px.

## Eye rules

- Place pupil and catchlight overlays inside the head transform container.
- Limit pupil travel to the visible iris area.
- Smooth both head and eye targets.
- Use a closed-eye sprite or eyelid frame for blinking.
- Do not cover photographic eyes with a flat white ellipse.

## Gait rules

Walking needs contact, passing, and opposite-contact poses. Running needs compression, launch, airborne extension, landing, and recovery.

Normalize each frame around the foot-contact or body-center anchor. If frames have different crops, pad them to the same canvas before runtime.
