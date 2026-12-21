# BREACH: ZERO HOUR — technical audit (2026-12-21)

## Scope and validation limits

Repository review covered Godot project settings, scene/script/resource references, player and viewmodel hierarchy, weapon data/controller/manager, mobile touch UI, mission construction, and audio assets. Godot 4 CLI/editor is not installed in this environment, so scene import, parser/runtime, Android export, and device profiling are not verified. Static inspection is not represented as gameplay testing.

## Findings

- Existing prototype contains a procedural collision-backed level, player controller with FPS/TPS camera and lean checks, two rifle scenes/data resources, generated WAV assets, mission/NPC/door/evidence/HUD systems, and mobile touch input.
- Weapon resources already reference separate AK-74M and M4A1 shot/reload WAVs and a dry-fire WAV. The firing logic decremented a single magazine count, treated `reserve_ammo` as a loose-round pool, and had no chamber state or magazine-check interaction. Shot playback had no pitch/volume variation.
- FPS weapon and arms are rendered on layer 2 while most world lighting uses layer 1, explaining the dark viewmodel. ADS transformed the whole weapon to a generic offset and did not guard against first-person viewmodel clipping.
- Mission objective text shares the upper-left region with weapon status; the level spawned duplicate wall labels at coincident positions.
- Known structural limits remain: NPCs/operative are procedural block-built meshes, suspects do not implement combat AI, squad roles/command logic and campaign beyond mission 1 are absent. No Git-ignored third-party assets or external code were found in the reviewed paths.

## Work plan

1. Repair viewmodel lighting/ADS, HUD layout and duplicated wall text.
2. Add explicit chamber and spare-magazine state, magazine-check action/animation/status and varied weapon sound playback. Keep AK/M4 sound files distinct; add no external assets.
3. Verify static references/lint; runtime testing remains blocked until Godot 4 is available.
