# BREACH: ZERO HOUR

Native Godot 4.x tactical action project targeting Android (mobile renderer compatibility profile). The current build now launches a small, playable “Last Call” residential-block mission with collision-backed rooms, interactable doors, suspect/civilian states, recoverable evidence, scoring, and local mission progress.

## Open and run

Open this folder in Godot 4.2 or later and run the project (main scene: `scenes/levels/last_call_mission.tscn`; the lower-level `scenes/levels/test_range.tscn` remains available). The project uses the GL Compatibility renderer for broader mobile device support.

### Desktop controls

- WASD: move relative to camera facing; mouse: look
- Shift: sprint; C: toggle crouch
- Q / E: lean left / right
- V: toggle FPS / over-shoulder TPS
- X: swap TPS shoulder
- Left mouse: fire; hold for automatic fire / click for semi-auto
- Right mouse: toggle ADS; R: reload; G: magazine check; B: switch AUTO/SEMI
- N: toggle night-vision image and flip the helmet device down/up
- 2: switch AK-74M / M4A1; I: inspect the active weapon
- Ammo HUD shows current magazine rounds, chamber state and spare magazines; G performs an animated magazine check with a fullness assessment
- F: interact with the currently targeted door, NPC or evidence; Ctrl: slow-walk; Q / E: lean left / right

The main scene is the playable vertical-slice mission “Last Call”: inspect and open three doors, restrain the suspect or stop the threat, secure the resident, recover the phone evidence, and receive a score report. Mission completion and the best score are stored locally in `user://breach_zero_hour.cfg`. On touch devices, use the `USE`, `SLOW`, and `LEAN L / LEAN R` controls.

### Touch controls

On Android/iOS, touch and drag on the left side creates a virtual stick centered at the initial touch point. Dragging on the right side looks around. The right-side CAM, SHOULDER, CROUCH, RUN, LEAN L, LEAN R, SLOW, USE, WEAP, ADS, MODE, NVG, RLD, MAG and FIRE controls are wired to camera, movement, interaction, weapon and vision actions. Hold FIRE for automatic shots; tap it for semi-auto fire.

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
