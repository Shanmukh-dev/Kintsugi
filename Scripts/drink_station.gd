class_name DrinkStation
extends Node2D
## Drinks are made by the player: hold still here for POUR_TIME seconds.
## It keeps the player busy while food cooks.

const POUR_TIME: float = 1.5
const SIZE: Vector2 = Vector2(28, 22)

@onready var interactable: Interactable = $Interactable

## Drink orders not poured yet: {"table_id": int, "dish": DishData}.
var pending: Array[Dictionary] = []
var _pour_progress: float = -1.0


func _ready() -> void:
	Events.order_taken.connect(_on_order_taken)
	Events.customer_left.connect(_on_customer_left)
	Events.spill.connect(func(table_id: int, dish: DishData, _at: Vector2) -> void:
		if dish.is_drink:
			pending.push_front({"table_id": table_id, "dish": dish})
			queue_redraw())
	interactable.interact = _on_pour
	interactable.can_use = func(player: Player) -> bool:
		return not pending.is_empty() and player.has_free_slot()
	interactable.get_prompt = func(_player: Player) -> String:
		return "Pour %s (T%d)" % [pending[0].dish.display_name, pending[0].table_id]


func _on_order_taken(table_id: int, dish: DishData) -> void:
	if dish.is_drink:
		pending.append({"table_id": table_id, "dish": dish})
		queue_redraw()


func _on_customer_left(table_id: int, happy: bool, _reason: StringName) -> void:
	if not happy:
		pending = pending.filter(func(order: Dictionary) -> bool: return order.table_id != table_id)
		queue_redraw()


func _on_pour(player: Player) -> void:
	var order: Dictionary = pending[0]
	_pour_progress = 0.0
	var tween := create_tween()
	tween.tween_property(self, "_pour_progress", 1.0, POUR_TIME)
	tween.tween_callback(queue_redraw)
	await tween.finished
	_pour_progress = -1.0
	# The customer may have left while we poured.
	if order in pending:
		pending.erase(order)
		player.add_dish(order.dish, order.table_id)
	queue_redraw()


func _process(_delta: float) -> void:
	if _pour_progress >= 0.0:
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(-SIZE / 2.0, SIZE)
	draw_rect(rect, Color(0.4, 0.55, 0.6))
	draw_rect(rect, Color(0.2, 0.3, 0.35), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-9, 3), "tea", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	if not pending.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(-3, -SIZE.y / 2.0 - 3), str(pending.size()),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.9, 0.4))
	if _pour_progress >= 0.0:
		draw_rect(Rect2(-SIZE.x / 2.0, SIZE.y / 2.0 + 2, SIZE.x * _pour_progress, 3), Color(1, 0.9, 0.4))
