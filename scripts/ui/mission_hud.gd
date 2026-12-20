extends CanvasLayer

@onready var objectives_label: Label = $Overlay/Objectives
@onready var interaction_label: Label = $Overlay/InteractionPrompt
@onready var debrief_panel: PanelContainer = $Overlay/DebriefPanel
@onready var report_label: Label = $Overlay/DebriefPanel/Report


func _ready() -> void:
	add_to_group("mission_hud")
	debrief_panel.visible = false
	var director := get_tree().get_first_node_in_group("mission_director")
	if director:
		director.connect("objectives_changed", Callable(self, "_on_objectives_changed"))
		director.connect("mission_completed", Callable(self, "_on_mission_completed"))
		_on_objectives_changed(str(director.call("get_objectives_text")))


func set_interaction_prompt(text: String) -> void:
	interaction_label.text = text
	interaction_label.visible = not text.is_empty()


func _on_objectives_changed(text: String) -> void:
	objectives_label.text = text


func _on_mission_completed(report: String) -> void:
	report_label.text = report + "\n\nProgress saved on this device."
	debrief_panel.visible = true
	interaction_label.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
