extends Area2D

signal clicked(interactable: Area2D)

@export var interact_name: String = ""
@export var is_interactable: bool = true
var interact: Callable = func():
	pass


func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event.is_action_pressed("ClickInteract") and is_interactable:
		get_viewport().set_input_as_handled()
		clicked.emit(self)
