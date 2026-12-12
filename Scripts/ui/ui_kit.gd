class_name UiKit
extends RefCounted
## Tiny helpers for the grey-box screens. Replace the screens freely: all game
## logic is in GameFlow / GameState / DialogueRunner, not here.

static func label(parent: Node, text: String, pos: Vector2, size: Vector2, font_size: int = 8,
		color: Color = Color.WHITE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if color.get_luminance() > 0.5:  # Outline only light text; dark text on paper stays crisp.
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 2)
	parent.add_child(l)
	return l


static func panel(parent: Node, rect: Rect2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = rect.position
	r.size = rect.size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


## A vertical menu of options; returns the labels. Highlight with highlight().
static func menu(parent: Node, options: PackedStringArray, pos: Vector2, width: float, font_size: int = 8) -> Array[Label]:
	var labels: Array[Label] = []
	for i in options.size():
		labels.append(label(parent, options[i], pos + Vector2(0, i * (font_size + 6)), Vector2(width, font_size + 4), font_size))
	return labels


static func highlight(labels: Array[Label], options: PackedStringArray, selected: int,
		selected_color: Color = Color(1, 0.9, 0.5), normal_color: Color = Color(0.85, 0.85, 0.85)) -> void:
	for i in labels.size():
		labels[i].text = ("> " if i == selected else "  ") + options[i]
		labels[i].add_theme_color_override("font_color", selected_color if i == selected else normal_color)
		if selected_color.get_luminance() <= 0.5:
			labels[i].add_theme_constant_override("outline_size", 0)
