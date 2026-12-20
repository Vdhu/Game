extends Control

@onready var ammo_label: Label = $AmmoLabel
@onready var mode_label: Label = $ModeLabel
@onready var nvg_label: Label = $NvgLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_connect_weapon.call_deferred()
	_connect_nvg.call_deferred()
	queue_redraw()


func _connect_nvg() -> void:
	var overlay := get_tree().get_first_node_in_group("nvg_screen_overlay")
	if overlay:
		overlay.mode_changed.connect(_on_nvg_changed)
		_on_nvg_changed(overlay.is_nvg_active())


func _on_nvg_changed(active: bool) -> void:
	nvg_label.text = "NVG ON" if active else "NVG OFF"
	nvg_label.visible = active


func _connect_weapon() -> void:
	var weapon := get_tree().get_first_node_in_group("player_weapon")
	if not weapon:
		return
	weapon.connect("ammo_changed", Callable(self, "_on_ammo_changed"))
	weapon.connect("fire_mode_changed", Callable(self, "_on_fire_mode_changed"))
	weapon.connect("ads_changed", Callable(self, "_on_ads_changed"))
	weapon.call("broadcast_state")


func _on_ammo_changed(magazine: int, reserve: int) -> void:
	ammo_label.text = "%02d  /  %03d" % [magazine, reserve]


func _on_fire_mode_changed(mode: String) -> void:
	mode_label.text = mode


func _on_ads_changed(_is_aiming: bool) -> void:
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var color := Color(0.91, 0.94, 0.9, 0.78)
	var gap := 5.0
	var length := 7.0
	draw_line(center + Vector2(-gap - length, 0), center + Vector2(-gap, 0), color, 2.0)
	draw_line(center + Vector2(gap, 0), center + Vector2(gap + length, 0), color, 2.0)
	draw_line(center + Vector2(0, -gap - length), center + Vector2(0, -gap), color, 2.0)
	draw_line(center + Vector2(0, gap), center + Vector2(0, gap + length), color, 2.0)
	draw_circle(center, 1.5, color)
