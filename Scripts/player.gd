class_name Player
extends CharacterBody2D
## Tetsuo. Top-down 8-directional movement, a tray of plates, and a short bow.
## Drawn as a grey box until real sprites exist (see _draw).

@export_group("Movement")
## Maximum movement speed in pixels per second (the game runs at 640x360).
@export_range(0.0, 2000.0, 5.0, "or_greater", "suffix:px/s")
var max_speed: float = 110.0
## Rate at which the player reaches max_speed (pixels per second^2).
@export_range(0.0, 10000.0, 10.0, "or_greater", "suffix:px/s²")
var acceleration: float = 10000.0
## Rate at which the player slows to a stop when no input is held (pixels per second^2).
@export_range(0.0, 10000.0, 10.0, "or_greater", "suffix:px/s²")
var deceleration: float = 10000.0

@export_group("Input Actions")
## Action names from Project Settings -> Input Map.
@export var move_left_action: StringName = &"Left"
@export var move_right_action: StringName = &"Right"
@export var move_up_action: StringName = &"Up"
@export var move_down_action: StringName = &"Down"

@export_group("Tray")
## How many items Tetsuo can carry. 2 in Chapter 1, up to 4 later.
@export_range(1, 6) var tray_capacity: int = 2

const BOW_TIME: float = 0.35
const DIRTY_COLOR: Color = Color(0.45, 0.35, 0.25)

## Last non-zero normalized movement direction (useful for facing/animations).
var facing_direction: Vector2 = Vector2.DOWN
## Items on the tray: {"kind": &"dish" or &"dirty", "dish": DishData or null, "table_id": int}.
var tray: Array[Dictionary] = []
## True while an interaction is running (taking an order, pouring). Blocks movement.
var is_busy: bool = false
## Multiplies max_speed. Puddles lower it while Tetsuo stands in them.
var speed_multiplier: float = 1.0

var _bow_time_left: float = 0.0


func _ready() -> void:
	# Floating mode treats all walls uniformly instead of applying platformer floor/ceiling logic.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("player")
	Events.customer_left.connect(_on_customer_left)


func _physics_process(delta: float) -> void:
	if _bow_time_left > 0.0:
		_bow_time_left -= delta
		if _bow_time_left <= 0.0:
			queue_redraw()

	var input_direction := Vector2.ZERO
	if not is_busy and not is_bowing():
		input_direction = _get_input_direction()

	if input_direction != Vector2.ZERO:
		facing_direction = input_direction.normalized()
		var target_velocity := input_direction * max_speed * speed_multiplier
		# Redirect or brake existing momentum when turning/reversing so movement never feels icy.
		var forward_speed := velocity.dot(facing_direction)
		if forward_speed < 0.0:
			velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)
		else:
			velocity = facing_direction * forward_speed
		velocity = velocity.move_toward(target_velocity, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)

	move_and_slide()


func _get_input_direction() -> Vector2:
	# Input.get_vector() normalizes diagonals and keeps analog stick tilt.
	return Input.get_vector(move_left_action, move_right_action, move_up_action, move_down_action)


# --- Bow -------------------------------------------------------------------

func play_bow() -> void:
	_bow_time_left = BOW_TIME
	queue_redraw()


func is_bowing() -> bool:
	return _bow_time_left > 0.0


# --- Tray ------------------------------------------------------------------

func free_slots() -> int:
	return tray_capacity - tray.size()


func has_free_slot() -> bool:
	return free_slots() > 0


func add_dish(dish: DishData, table_id: int) -> bool:
	if not has_free_slot():
		return false
	tray.append({"kind": &"dish", "dish": dish, "table_id": table_id})
	queue_redraw()
	return true


func add_dirty() -> bool:
	if not has_free_slot():
		return false
	tray.append({"kind": &"dirty", "dish": null, "table_id": 0})
	queue_redraw()
	return true


func has_dish_for_table(table_id: int) -> bool:
	for item in tray:
		if item.kind == &"dish" and item.table_id == table_id:
			return true
	return false


## Removes and returns the first dish for this table, or null.
func take_dish_for_table(table_id: int) -> DishData:
	for i in tray.size():
		if tray[i].kind == &"dish" and tray[i].table_id == table_id:
			var dish: DishData = tray[i].dish
			tray.remove_at(i)
			queue_redraw()
			return dish
	return null


func has_dirty() -> bool:
	for item in tray:
		if item.kind == &"dirty":
			return true
	return false


## Drops every dirty item. Returns how many were dropped.
func remove_all_dirty() -> int:
	var before := tray.size()
	tray = tray.filter(func(item: Dictionary) -> bool: return item.kind != &"dirty")
	queue_redraw()
	return before - tray.size()


## True if anything that can spill is on the tray (dishes, not dirty plates).
func is_carrying_food() -> bool:
	for item in tray:
		if item.kind == &"dish":
			return true
	return false


## Drops the most recently picked-up dish (a collision). Emits Events.spill.
## The kitchen or drinks station makes it again. Returns false if nothing fell.
func spill_top_dish() -> bool:
	for i in range(tray.size() - 1, -1, -1):
		if tray[i].kind == &"dish":
			var item: Dictionary = tray[i]
			tray.remove_at(i)
			queue_redraw()
			GameState.record_spill()
			Events.spill.emit(item.table_id, item.dish, global_position)
			return true
	return false


func _on_customer_left(table_id: int, happy: bool, _reason: StringName) -> void:
	# Food for a customer who walked out is wasted: it becomes dirty dishes.
	if happy:
		return
	for item in tray:
		if item.kind == &"dish" and item.table_id == table_id:
			item.kind = &"dirty"
			item.dish = null
	queue_redraw()


# --- Grey-box drawing (replace with an AnimatedSprite2D when art arrives) ---

func _draw() -> void:
	var squash := 0.75 if is_bowing() else 1.0
	var height := 20.0 * squash
	draw_rect(Rect2(-6, -height, 12, height), Color(0.3, 0.34, 0.42))
	draw_circle(Vector2(0, -height - 4), 4.0, Color(0.93, 0.78, 0.65))
	for i in tray.size():
		var item: Dictionary = tray[i]
		var color: Color = DIRTY_COLOR if item.kind == &"dirty" else item.dish.color
		var slot := Rect2(-tray_capacity * 3.5 + i * 7.0, -height - 16, 6, 4)
		draw_rect(slot, color)
		draw_rect(slot, Color.BLACK, false, 1.0)
