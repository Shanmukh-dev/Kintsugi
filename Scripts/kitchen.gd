class_name Kitchen
extends Node2D
## Haru's kitchen. Cooks food orders by itself on a few burners, then puts the
## plates on the pass. If the pass is full, finished food waits on the burner
## and the kitchen stalls, so leaving plates there hurts.

const PICK_UP_TIME: float = 0.15
const COUNTER_SIZE: Vector2 = Vector2(180, 36)

@export_range(1, 6) var burners: int = 2
@export_range(1, 8) var pass_slots: int = 3

@onready var pass_interactable: Interactable = $Pass/Interactable

## Orders waiting for a burner: {"table_id": int, "dish": DishData}.
var queue: Array[Dictionary] = []
## On the burners: {"table_id": int, "dish": DishData, "time_left": float}.
var cooking: Array[Dictionary] = []
## Ready plates: {"table_id": int, "dish": DishData}.
var pass_plates: Array[Dictionary] = []


func _ready() -> void:
	Events.order_taken.connect(_on_order_taken)
	Events.customer_left.connect(_on_customer_left)
	Events.spill.connect(_on_spill)
	pass_interactable.interact = _on_pick_up
	pass_interactable.can_use = func(player: Player) -> bool:
		return not pass_plates.is_empty() and player.has_free_slot()
	pass_interactable.get_prompt = func(_player: Player) -> String:
		return "Pick up (%d)" % pass_plates.size()


func _process(delta: float) -> void:
	for job in cooking:
		job.time_left = maxf(job.time_left - delta, 0.0)

	for job in cooking.duplicate():
		if job.time_left <= 0.0 and pass_plates.size() < pass_slots:
			cooking.erase(job)
			pass_plates.append({"table_id": job.table_id, "dish": job.dish})
			Events.dish_ready.emit(job.table_id, job.dish)

	while cooking.size() < burners and not queue.is_empty():
		var job: Dictionary = queue.pop_front()
		job.time_left = job.dish.cook_time
		cooking.append(job)

	queue_redraw()


func _on_order_taken(table_id: int, dish: DishData) -> void:
	if not dish.is_drink:
		queue.append({"table_id": table_id, "dish": dish})


func _on_spill(table_id: int, dish: DishData, _at: Vector2) -> void:
	# A spilled plate is cooked again, at the front of the queue.
	if not dish.is_drink:
		queue.push_front({"table_id": table_id, "dish": dish})


func _on_customer_left(table_id: int, happy: bool, _reason: StringName) -> void:
	if happy:
		return
	# Nobody is waiting for this food any more.
	var keep := func(job: Dictionary) -> bool: return job.table_id != table_id
	queue = queue.filter(keep)
	cooking = cooking.filter(keep)
	pass_plates = pass_plates.filter(keep)


func _on_pick_up(player: Player) -> void:
	while not pass_plates.is_empty() and player.has_free_slot():
		var plate: Dictionary = pass_plates.pop_front()
		player.add_dish(plate.dish, plate.table_id)
	await get_tree().create_timer(PICK_UP_TIME).timeout


func _draw() -> void:
	var counter := Rect2(-COUNTER_SIZE / 2.0, COUNTER_SIZE)
	draw_rect(counter, Color(0.75, 0.75, 0.72))
	draw_rect(counter, Color(0.35, 0.35, 0.35), false, 1.0)
	var font := ThemeDB.fallback_font

	# Burners along the back, with a progress bar each.
	for i in burners:
		var spot := Rect2(-COUNTER_SIZE.x / 2.0 + 8 + i * 26, -COUNTER_SIZE.y / 2.0 + 4, 22, 12)
		draw_rect(spot, Color(0.2, 0.2, 0.22))
		if i < cooking.size():
			var job: Dictionary = cooking[i]
			var done: float = 1.0 - job.time_left / maxf(job.dish.cook_time, 0.01)
			draw_rect(Rect2(spot.position, Vector2(spot.size.x * done, spot.size.y)), job.dish.color)

	if not queue.is_empty():
		draw_string(font, Vector2(COUNTER_SIZE.x / 2.0 - 40, -COUNTER_SIZE.y / 2.0 + 12),
			"queue %d" % queue.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.BLACK)

	# The pass along the front: ready plates with their table numbers.
	for i in pass_slots:
		var slot := Rect2(-pass_slots * 13.0 + i * 26 + 2, 2, 22, 14)
		draw_rect(slot, Color(0.9, 0.9, 0.88), false, 1.0)
		if i < pass_plates.size():
			var plate: Dictionary = pass_plates[i]
			draw_rect(slot.grow(-2), plate.dish.color)
			draw_string(font, slot.position + Vector2(8, 11), str(plate.table_id),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.BLACK)
