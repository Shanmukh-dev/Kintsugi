class_name DialogueBox
extends Control
## Shows a DialogueRunner: speaker, typewriter text, choices. Used by the full-screen
## dialogue scene and by the in-level overlay. Frontend: restyle freely.

signal closed(dialogue_id: String)

const CHARS_PER_SECOND: float = 45.0

var runner := DialogueRunner.new()

var _name_label: Label
var _text_label: Label
var _hint_label: Label
var _choice_labels: Array[Label] = []
var _choices: PackedStringArray = []
var _selected: int = 0
var _reveal: float = 0.0
var _full_text: String = ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.panel(self, Rect2(16, 256, 608, 92), Color(0.05, 0.05, 0.08, 0.92))
	_name_label = UiKit.label(self, "", Vector2(26, 260), Vector2(300, 12), 8, Color(1, 0.85, 0.5))
	_text_label = UiKit.label(self, "", Vector2(26, 274), Vector2(588, 60), 8)
	_hint_label = UiKit.label(self, "E", Vector2(600, 336), Vector2(20, 10), 8, Color(1, 1, 1, 0.5))
	runner.line_shown.connect(_on_line)
	runner.choices_shown.connect(_on_choices)
	runner.finished.connect(func(id: String) -> void:
		hide()
		closed.emit(id))


func play(dialogue_id: String) -> void:
	show()
	runner.start(dialogue_id)


func _on_line(speaker: String, text: String) -> void:
	_clear_choices()
	_name_label.text = speaker
	_full_text = text
	_reveal = 0.0
	_text_label.text = ""


func _on_choices(options: PackedStringArray) -> void:
	_full_text = ""
	_text_label.text = ""
	_name_label.text = ""
	_clear_choices()
	_choices = options
	_selected = 0
	_choice_labels = UiKit.menu(self, options, Vector2(26, 266), 580)
	UiKit.highlight(_choice_labels, _choices, _selected)


func _clear_choices() -> void:
	for l in _choice_labels:
		l.queue_free()
	_choice_labels.clear()
	_choices = PackedStringArray()


func _process(delta: float) -> void:
	if _full_text.is_empty() or _reveal >= _full_text.length():
		return
	_reveal += CHARS_PER_SECOND * delta
	_text_label.text = _full_text.substr(0, int(_reveal))


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not runner.is_running:
		return
	if not _choices.is_empty():
		if event.is_action_pressed("Up"):
			_selected = wrapi(_selected - 1, 0, _choices.size())
			UiKit.highlight(_choice_labels, _choices, _selected)
		elif event.is_action_pressed("Down"):
			_selected = wrapi(_selected + 1, 0, _choices.size())
			UiKit.highlight(_choice_labels, _choices, _selected)
		elif event.is_action_pressed("Advance"):
			get_viewport().set_input_as_handled()
			runner.choose(_selected)
		return
	if event.is_action_pressed("Advance"):
		get_viewport().set_input_as_handled()
		if _reveal < _full_text.length():
			_reveal = _full_text.length()  # First press finishes the line.
			_text_label.text = _full_text
		else:
			runner.advance()
