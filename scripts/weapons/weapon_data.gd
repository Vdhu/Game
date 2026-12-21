class_name WeaponData
extends Resource

@export var weapon_name := ""
@export_enum("Assault rifle", "Submachine gun", "Shotgun") var weapon_type := "Assault rifle"
@export_range(1.0, 1200.0) var rounds_per_minute := 600.0
@export_range(1, 100) var magazine_capacity := 30
@export_range(0, 20) var reserve_magazines := 3
@export_range(0.1, 10.0, 0.05) var reload_seconds := 2.3
@export_range(0.005, 0.2, 0.001) var hip_spread := 0.006
@export_range(0.001, 0.05, 0.001) var ads_spread := 0.0015
@export_range(0.0, 1.0, 0.01) var recoil_per_shot := 0.06
@export_range(40.0, 100.0) var ads_fov := 54.0
# Resource paths avoid a circular dependency between a weapon scene and its data resource.
@export_file("*.tscn") var fps_model_path := ""
@export_file("*.tscn") var tps_model_path := ""
@export var shot_sound: AudioStream
@export var reload_sound: AudioStream
@export var empty_sound: AudioStream
