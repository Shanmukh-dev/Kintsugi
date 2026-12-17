class_name DialogueRunner
extends RefCounted
## Plays one dialogue block. Knows nothing about screens: a frontend connects to the
## signals, shows lines and choices, and calls advance() or choose().
##
##   var runner := DialogueRunner.new()
##   runner.line_shown.connect(show_line)
##   runner.choices_shown.connect(show_choices)
##   runner.finished.connect(close)
##   runner.start("prologue_izakaya")
##   ...on key press: runner.advance()   /   on choice: runner.choose(index)

signal line_shown(speaker: String, text: String)
signal choices_shown(options: PackedStringArray)
signal background_changed(key: String)
signal finished(dialogue_id: String)

var dialogue_id: String = ""
var is_running: bool = false

var _commands: Array = []
var _index: int = 0
var _waiting_choice: Dictionary = {}


## Returns false if the block doesn't exist (finished is still emitted, so flows never hang).
func start(block_id: String) -> bool:
	dialogue_id = block_id
	_commands = DialogueLibrary.get_block(block_id)
	_index = 0
	_waiting_choice = {}
	is_running = true
	_step()
	return not _commands.is_empty()


## Call when the player presses to continue after a line.
func advance() -> void:
	if not is_running or is_waiting_for_choice():
		return
	_step()


func is_waiting_for_choice() -> bool:
	return not _waiting_choice.is_empty()


## The options currently shown (after conditions), or empty.
func current_options() -> Array:
	return _waiting_choice.get("options", [])


func choose(option_index: int) -> void:
	if not is_waiting_for_choice():
		return
	var options: Array = _waiting_choice.options
	var picked: Dictionary = options[clampi(option_index, 0, options.size() - 1)]
	GameState.set_flag(_waiting_choice.flag, picked.value)
	GameState.set_flag(_waiting_choice.flag + "_text", picked.text)
	_waiting_choice = {}
	_step()


func _step() -> void:
	while _index < _commands.size():
		var command: Dictionary = _commands[_index]
		_index += 1
		if not _condition_true(command.get("if")):
			continue
		match command.type:
			"bg":
				background_changed.emit(command.key)
			"set":
				GameState.set_flag(command.flag, fill(command.value))
			"line":
				line_shown.emit(command.speaker, fill(command.text))
				return
			"choice":
				_waiting_choice = command
				var texts := PackedStringArray()
				for option in command.options:
					texts.append(fill(option.text))
				choices_shown.emit(texts)
				return
	is_running = false
	finished.emit(dialogue_id)


static func _condition_true(condition) -> bool:
	if condition == null:
		return true
	var value := GameState.get_flag(condition.flag)
	return value == condition.value if condition.op == "=" else value != condition.value


## Replaces {flag} with the flag's value.
static func fill(text: String) -> String:
	if not "{" in text:
		return text
	var regex := RegEx.create_from_string("\\{([A-Za-z0-9_]+)\\}")
	var out := text
	for m in regex.search_all(text):
		out = out.replace(m.get_string(0), GameState.get_flag(m.get_string(1)))
	return out
