class_name Table
extends Node2D
## A table with one seat (groups come in layer 6). Hands interaction to its customer,
## and needs clearing after a customer has eaten.

enum State { FREE, OCCUPIED, DIRTY }

const CLEAR_TIME: float = 0.25
const SIZE: Vector2 = Vector2(44, 24)

## Shown on the table and printed on plates, so the player knows where food goes.
@export var table_id: int = 1

@onready var interactable: Interactable = $Interactable
@onready var seat: Marker2D = $Seat

var state: State = State.FREE
var customer: Customer = null


func _ready() -> void:
	add_to_group("tables")
	interactable.interact = _on_interact
	interactable.can_use = _can_use
	interactable.get_prompt = _get_prompt
	interactable.bow = _on_bow
	interactable.can_bow = _can_bow
	interactable.remember = func(player: Player) -> void:
		if customer:
			customer.remember(player)
	interactable.can_remember = func(player: Player) -> bool:
		return customer != null and customer.can_be_remembered(player)
	queue_redraw()


func is_free() -> bool:
	return state == State.FREE and customer == null


func seat_customer(new_customer: Customer) -> void:
	customer = new_customer
	state = State.OCCUPIED
	customer.left_table.connect(_on_customer_left_table)
	queue_redraw()


func _on_customer_left_table(_customer: Customer, ate: bool) -> void:
	customer = null
	state = State.DIRTY if ate else State.FREE
	queue_redraw()


func _can_use(player: Player) -> bool:
	match state:
		State.DIRTY:
			return player.has_free_slot()
		State.OCCUPIED:
			return customer != null and customer.can_be_served_by(player)
	return false


func _get_prompt(player: Player) -> String:
	if state == State.DIRTY:
		return "Clear table %d" % table_id
	if customer:
		return customer.prompt_for(player)
	return ""


func _on_interact(player: Player) -> void:
	if state == State.DIRTY:
		player.add_dirty()
		state = State.FREE
		queue_redraw()
		await get_tree().create_timer(CLEAR_TIME).timeout
	elif customer:
		await customer.serve(player)


func _can_bow(player: Player) -> bool:
	return customer != null and customer.can_be_bowed_to(player)


func _on_bow(player: Player) -> void:
	if customer:
		customer.receive_bow(player)


func _draw() -> void:
	var rect := Rect2(-SIZE / 2.0, SIZE)
	draw_rect(rect, Color(0.55, 0.42, 0.3))
	draw_rect(rect, Color(0.3, 0.22, 0.15), false, 1.0)
	if state == State.DIRTY:
		draw_circle(Vector2(-8, 0), 3.0, Color(0.85, 0.85, 0.8))
		draw_circle(Vector2(6, -2), 3.0, Color(0.85, 0.85, 0.8))
	draw_string(ThemeDB.fallback_font, Vector2(-3, SIZE.y / 2.0 - 3), str(table_id),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.8))
