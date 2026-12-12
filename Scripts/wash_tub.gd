class_name WashTub
extends Node2D
## Where dirty dishes (and wasted food) go.

const DROP_TIME: float = 0.2
const SIZE: Vector2 = Vector2(28, 22)

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	interactable.interact = _on_drop
	interactable.can_use = func(player: Player) -> bool: return player.has_dirty()
	interactable.interact_name = "Drop dishes"


func _on_drop(player: Player) -> void:
	player.remove_all_dirty()
	await get_tree().create_timer(DROP_TIME).timeout


func _draw() -> void:
	var rect := Rect2(-SIZE / 2.0, SIZE)
	draw_rect(rect, Color(0.5, 0.6, 0.7))
	draw_rect(rect.grow(-4), Color(0.3, 0.45, 0.6))
	draw_string(ThemeDB.fallback_font, Vector2(-11, SIZE.y / 2.0 + 9), "wash", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
