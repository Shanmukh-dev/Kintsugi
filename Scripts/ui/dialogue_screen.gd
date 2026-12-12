extends Control
## Full-screen dialogue (prologue, messages, montage, day intros). Shows the @bg key as
## a placeholder until the artist's stills exist (Assets/Stills/<key>.png is used if present).

const PREVIEW_BLOCK: String = "prologue_lobby"

var _box: DialogueBox
var _bg_rect: ColorRect
var _bg_image: TextureRect
var _bg_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect = UiKit.panel(self, Rect2(0, 0, 640, 360), Color(0.08, 0.09, 0.12))
	_bg_image = TextureRect.new()
	_bg_image.size = Vector2(640, 360)
	_bg_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_image)
	_bg_label = UiKit.label(self, "", Vector2(0, 110), Vector2(640, 20), 8, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_CENTER)
	_box = DialogueBox.new()
	add_child(_box)
	_box.runner.background_changed.connect(_on_background)
	_box.closed.connect(func(_id: String) -> void: GameFlow.dialogue_finished())
	var block := GameFlow.current_dialogue_id if not GameFlow.current_dialogue_id.is_empty() else PREVIEW_BLOCK
	_box.play.call_deferred(block)


func _on_background(key: String) -> void:
	var path := "res://Assets/Stills/%s.png" % key
	if ResourceLoader.exists(path):
		_bg_image.texture = load(path)
		_bg_label.text = ""
	else:
		_bg_image.texture = null
		_bg_label.text = "[ %s ]" % key
