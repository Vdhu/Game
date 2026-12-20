# BREACH: ZERO HOUR

Native Godot 4.x tactical action project targeting Android (mobile renderer compatibility profile). This repository now contains the first playable foundation: a collision-backed indoor test range, a modular block-built R6 operative, mouse/keyboard locomotion, two camera modes, and an Android touch-control overlay.

## Open and run

Open this folder in Godot 4.2 or later and run `scenes/levels/test_range.tscn` (also configured as the project main scene). The project uses the GL Compatibility renderer for broader mobile device support.

### Desktop controls

- WASD: move relative to camera facing; mouse: look
- Shift: sprint; C: toggle crouch
- Q / E: lean left / right
- V: toggle FPS / over-shoulder TPS
- X: swap TPS shoulder

### Touch controls

On Android/iOS, the on-screen left virtual stick moves the player. Dragging on the right side looks around. The right-side CAM, CROUCH and RUN hit areas invoke their corresponding actions. Camera switching currently toggles between FPS and TPS; shoulder swapping is available from keyboard/controller action map and will get a touch affordance in a later input customization pass.

## Project structure

- `scenes/actors/` reusable player and character scenes
- `scenes/levels/` playable spaces
- `scenes/ui/` UI scenes
- `scripts/player/` movement, view and character presentation components
- `scripts/levels/` test-range construction and environment setup
- `scripts/ui/` touch input overlay
- `scripts/systems/` future independent game systems
- `resources/` shared materials and data resources
- `assets/` imported model, audio and texture source assets
- `tests/` automated/static checks

## Current limits

This is a foundation, not a completed production game. The test range geometry is assembled by a dedicated scene script from reusable primitives; character gait is procedural, not a motion-capture animation set. The TPS view has no camera obstruction spring arm yet. Godot is not installed in the authoring environment, so editor import, runtime play, Android export, and device performance have not been verified here. Please validate by opening the project in Godot 4.2+ before building on it.
