extends Control
## The final card.


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.panel(self, Rect2(0, 0, 640, 360), Color(0.98, 0.93, 0.82))
	var ink := Color(0.2, 0.15, 0.1)
	UiKit.label(self, "一期一会", Vector2(0, 120), Vector2(640, 24), 16, ink, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.label(self, "One time, one meeting.", Vector2(0, 150), Vector2(640, 12), 8, ink, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.label(self, "Thank you for playing.", Vector2(0, 200), Vector2(640, 12), 8, ink, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.label(self, "E", Vector2(0, 330), Vector2(640, 12), 8, Color(0.5, 0.45, 0.4), HORIZONTAL_ALIGNMENT_CENTER)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("Advance"):
		GameFlow.quit_to_title()
