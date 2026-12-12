extends Control
## Haru's ledger after each day: good news first, then the gap, then one tip.
## Reads GameFlow.last_summary (keys documented in DayDirector.build_summary).

var _summary: Dictionary
var _asking_slower: bool = false
var _options := PackedStringArray(["Yes, a bit slower", "No, I'm fine"])
var _option_labels: Array[Label] = []
var _selected: int = 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_summary = GameFlow.last_summary
	UiKit.panel(self, Rect2(0, 0, 640, 360), Color(0.93, 0.89, 0.8))
	var ink := Color(0.15, 0.12, 0.1)
	UiKit.label(self, str(_summary.get("title", "Today")), Vector2(40, 24), Vector2(560, 16), 16, ink)
	var lanterns := int(_summary.get("lanterns", 1))
	UiKit.label(self, "Lanterns  " + "* ".repeat(lanterns) + "- ".repeat(3 - lanterns), Vector2(40, 52), Vector2(560, 12), 8, ink)

	var lines: Array[String] = []
	lines.append("Served with a smile: %d" % int(_summary.get("served", 0)))
	if int(_summary.get("remembered", 0)) > 0:
		lines.append("Regulars remembered: %d" % int(_summary.remembered))
	lines.append("Earned today: %s  (tips %s)" % [GameState.format_yen(int(_summary.get("money", 0))), GameState.format_yen(int(_summary.get("tips", 0)))])
	if int(_summary.get("jar_goal", 0)) > 0:
		lines.append("Savings jar: %s of %s" % [GameState.format_yen(int(_summary.jar)), GameState.format_yen(int(_summary.jar_goal))])
	if int(_summary.get("left", 0)) > 0:
		lines.append("Left before we got to them: %d" % int(_summary.left))
	if int(_summary.get("short_by", 0)) > 0:
		lines.append("We're %s short today. We'll make it up tomorrow." % GameState.format_yen(int(_summary.short_by)))
	UiKit.label(self, "\n".join(lines), Vector2(40, 76), Vector2(560, 120), 8, ink)
	UiKit.label(self, "Haru: \"%s\"" % _summary.get("hint", ""), Vector2(40, 200), Vector2(560, 40), 8, Color(0.45, 0.2, 0.15))

	if _summary.get("offer_slower", false):
		_asking_slower = true
		UiKit.label(self, "Haru: \"Want to take it a bit slower for a while?\"", Vector2(40, 250), Vector2(560, 12), 8, ink)
		_option_labels = UiKit.menu(self, _options, Vector2(52, 268), 300)
		UiKit.highlight(_option_labels, _options, _selected, Color(0.6, 0.2, 0.1), Color(0.3, 0.25, 0.2))
	else:
		UiKit.label(self, "E to walk home", Vector2(40, 330), Vector2(560, 12), 8, Color(0.4, 0.35, 0.3))


func _unhandled_input(event: InputEvent) -> void:
	if _asking_slower and (event.is_action_pressed("Up") or event.is_action_pressed("Down")):
		_selected = 1 - _selected
		UiKit.highlight(_option_labels, _options, _selected, Color(0.6, 0.2, 0.1), Color(0.3, 0.25, 0.2))
	elif event.is_action_pressed("Advance"):
		get_viewport().set_input_as_handled()
		set_process_unhandled_input(false)
		GameFlow.ledger_finished(_asking_slower and _selected == 0)
