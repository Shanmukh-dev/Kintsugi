extends Control
## Grey-box title: New game, Continue, Story mode, Quit.

var _options: PackedStringArray
var _labels: Array[Label] = []
var _selected: int = 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.panel(self, Rect2(0, 0, 640, 360), Color(0.08, 0.09, 0.12))
	UiKit.label(self, "KINTSUGI", Vector2(0, 90), Vector2(640, 24), 16, Color(0.95, 0.8, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.label(self, "(working title)", Vector2(0, 114), Vector2(640, 12), 8, Color(1, 1, 1, 0.4), HORIZONTAL_ALIGNMENT_CENTER)
	_build_menu()


func _build_menu() -> void:
	for l in _labels:
		l.queue_free()
	_options = PackedStringArray()
	if GameState.has_save():
		_options.append("Continue")
	_options.append("New game")
	_options.append("Story mode: %s" % ("on" if GameState.story_mode else "off"))
	_options.append("Quit")
	_selected = clampi(_selected, 0, _options.size() - 1)
	_labels = UiKit.menu(self, _options, Vector2(270, 170), 200)
	UiKit.highlight(_labels, _options, _selected)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("Up"):
		_selected = wrapi(_selected - 1, 0, _options.size())
		UiKit.highlight(_labels, _options, _selected)
	elif event.is_action_pressed("Down"):
		_selected = wrapi(_selected + 1, 0, _options.size())
		UiKit.highlight(_labels, _options, _selected)
	elif event.is_action_pressed("Advance"):
		get_viewport().set_input_as_handled()
		var choice := _options[_selected]
		if choice == "Continue":
			GameFlow.continue_game()
		elif choice == "New game":
			GameFlow.new_game()
		elif choice.begins_with("Story mode"):
			GameState.story_mode = not GameState.story_mode
			_build_menu()
		elif choice == "Quit":
			get_tree().quit()
