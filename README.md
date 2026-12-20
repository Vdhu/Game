# BREACH: ZERO HOUR

Native Godot 4.x tactical action project targeting Android (mobile renderer compatibility profile). The current visual prototype includes a collision-backed abandoned-building interior with textured tile and concrete surfaces, reusable security doors and furniture props, a detailed modular block-built R6 operative, mouse/keyboard locomotion, FPS/TPS cameras, and an Android touch-control overlay.

## Open and run

Open this folder in Godot 4.2 or later and run `scenes/levels/test_range.tscn` (also configured as the project main scene). The project uses the GL Compatibility renderer for broader mobile device support.

### Desktop controls

- WASD: move relative to camera facing; mouse: look
- Shift: sprint; C: toggle crouch
- Q / E: lean left / right
- V: toggle FPS / over-shoulder TPS
- X: swap TPS shoulder
- Left mouse: fire; hold for automatic fire / click for semi-auto
- Right mouse: toggle ADS; R: reload; B: switch AUTO/SEMI
- N: toggle night-vision image and flip the helmet device down/up
- 2: switch AK-74M / M4A1; I: inspect the active weapon

### Touch controls

On Android/iOS, touch and drag on the left side creates a virtual stick centered at the initial touch point. Dragging on the right side looks around. The right-side CAM, SHOULDER, CROUCH, RUN, WEAP, ADS, MODE, NVG, RLD and FIRE controls are wired to camera, player, weapon and vision actions. Hold FIRE for automatic shots; tap it for semi-auto fire.

## Project structure

- `scenes/actors/` reusable player and character scenes
- `scenes/levels/` playable spaces
- `scenes/ui/` UI scenes
- `scripts/player/` movement, view and character presentation components
- `scripts/levels/` test-range construction and environment setup
- `scripts/ui/` touch input overlay
- `scripts/systems/` future independent game systems
- `resources/` shared materials and data resources
- `assets/` source audio and generated tileable surface textures

## Current limits

This remains a prototype, not a completed production game. The building shell and dressing are assembled by a focused level script; doors and furniture are reusable collision-backed scenes. Character gait remains procedural rather than a motion-capture animation set. The TPS SpringArm checks world geometry but has not been runtime-validated. Godot is not installed in the authoring environment, so editor import, runtime play, Android export, and device performance have not been verified. Please open the project in Godot 4.2+ and validate on the target device before relying on performance or collision behavior.
