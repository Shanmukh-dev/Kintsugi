extends CanvasLayer
## In-level dialogue (e.g. Michiko's order on the last day). Pauses the level while open.
## Listens for Events.dialogue_requested.

var _box: DialogueBox


func _ready() -> void:
	add_to_group("dialogue_overlay")
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = DialogueBox.new()
	add_child(_box)
	_box.hide()
	_box.closed.connect(func(id: String) -> void:
		get_tree().paused = false
		Events.dialogue_overlay_finished.emit(id))
	Events.dialogue_requested.connect(func(id: String) -> void:
		get_tree().paused = true
		_box.play(id))
