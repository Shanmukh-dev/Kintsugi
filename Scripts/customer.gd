class_name Customer
extends Node2D
## One customer: walks in, waits for the waiter, orders, waits for food, eats,
## pays and leaves. Two patience timers drive the pressure, and a bow buys time.

signal left_table(customer: Customer, ate: bool)

enum State { ARRIVING, WAITING_ORDER, ORDERING, WAITING_FOOD, EATING, LEAVING }
enum Mood { CONTENT, RESTLESS, UPSET }

## Seconds to wait for the waiter after sitting down (before patience_mult).
const ORDER_PATIENCE: float = 10.0
## Seconds to wait for food after ordering (before patience_mult).
const FOOD_PATIENCE: float = 18.0
const TAKE_ORDER_TIME: float = 0.5
## A bow restores this share of full patience, once per mood step.
const BOW_RESTORE: float = 0.3
const WALK_SPEED: float = 70.0
## Tip as a share of the price, by mood at delivery.
const TIPS: Array[float] = [0.3, 0.1, 0.0]
const MOOD_COLORS: Array[Color] = [Color(0.45, 0.8, 0.45), Color(0.95, 0.8, 0.3), Color(0.9, 0.35, 0.3)]

var type: CustomerType
var order: DishData
var table: Table
var exit_position: Vector2
var state: State = State.ARRIVING
var patience: float = 0.0
var patience_max: float = 1.0

var _bowed_moods: Dictionary = {}
var _bow_flash: float = 0.0


## Call before adding to the tree.
func setup(customer_type: CustomerType, dish: DishData, start_position: Vector2, target_table: Table) -> void:
	type = customer_type
	order = dish
	position = start_position
	exit_position = start_position
	table = target_table


func _ready() -> void:
	add_to_group("customers")
	_walk_to(table.seat.global_position, _start_waiting_for_order)


func _process(delta: float) -> void:
	if _bow_flash > 0.0:
		_bow_flash -= delta
	if state == State.WAITING_ORDER or state == State.WAITING_FOOD:
		patience -= delta
		if patience <= 0.0:
			_leave_unhappy()
	queue_redraw()


func mood() -> Mood:
	var ratio := patience / patience_max
	if ratio > 0.5:
		return Mood.CONTENT
	if ratio > 0.2:
		return Mood.RESTLESS
	return Mood.UPSET


# --- Called by the table -----------------------------------------------------

func can_be_served_by(player: Player) -> bool:
	match state:
		State.WAITING_ORDER:
			return true
		State.WAITING_FOOD:
			return player.has_dish_for_table(table.table_id)
	return false


func prompt_for(_player: Player) -> String:
	match state:
		State.WAITING_ORDER:
			return "Take order"
		State.WAITING_FOOD:
			return "Serve %s" % order.display_name
	return ""


func serve(player: Player) -> void:
	if state == State.WAITING_ORDER:
		state = State.ORDERING
		await get_tree().create_timer(TAKE_ORDER_TIME).timeout
		if state != State.ORDERING:
			return
		_start_patience(FOOD_PATIENCE)
		state = State.WAITING_FOOD
		Events.order_taken.emit(table.table_id, order)
	elif state == State.WAITING_FOOD:
		var dish := player.take_dish_for_table(table.table_id)
		if dish:
			Events.dish_delivered.emit(table.table_id, dish)
			_eat(mood())


func can_be_bowed_to(_player: Player) -> bool:
	var waiting := state == State.WAITING_ORDER or state == State.WAITING_FOOD
	return waiting and not _bowed_moods.has(mood())


func receive_bow(_player: Player) -> void:
	if not can_be_bowed_to(_player):
		return
	_bowed_moods[mood()] = true
	patience = minf(patience + patience_max * BOW_RESTORE, patience_max)
	_bow_flash = 0.4


# --- Internal ----------------------------------------------------------------

func _start_patience(base_seconds: float) -> void:
	patience_max = base_seconds * type.patience_mult
	patience = patience_max
	_bowed_moods.clear()


func _start_waiting_for_order() -> void:
	_start_patience(ORDER_PATIENCE)
	state = State.WAITING_ORDER


func _eat(mood_at_delivery: Mood) -> void:
	state = State.EATING
	await get_tree().create_timer(type.eat_time).timeout
	var price := roundi(order.price * type.pay_mult)
	var tip := roundi(price * TIPS[mood_at_delivery])
	GameState.add_money(price + tip)
	Events.customer_paid.emit(table.table_id, price + tip, tip)
	Events.customer_left.emit(table.table_id, true, &"")
	_leave(true)


func _leave_unhappy() -> void:
	var reason: StringName = &"order" if state == State.WAITING_ORDER else &"food"
	Events.customer_left.emit(table.table_id, false, reason)
	_leave(false)


func _leave(ate: bool) -> void:
	state = State.LEAVING
	left_table.emit(self, ate)
	_walk_to(exit_position, queue_free)


func _walk_to(target: Vector2, then: Callable) -> void:
	var seconds := global_position.distance_to(target) / WALK_SPEED
	var tween := create_tween()
	tween.tween_property(self, "global_position", target, seconds)
	tween.tween_callback(then)


# --- Grey-box drawing --------------------------------------------------------

func _draw() -> void:
	var body_color := type.color if type else Color.GRAY
	draw_rect(Rect2(-5, -16, 10, 16), body_color)
	draw_circle(Vector2(0, -19), 3.5, Color(0.93, 0.78, 0.65))

	var bubble := Vector2(0, -32)
	match state:
		State.WAITING_ORDER, State.WAITING_FOOD:
			var ring_color: Color = Color.WHITE if _bow_flash > 0.0 else MOOD_COLORS[mood()]
			draw_circle(bubble, 6.0, Color(0, 0, 0, 0.5))
			draw_arc(bubble, 6.0, -PI / 2.0, -PI / 2.0 + TAU * (patience / patience_max), 20, ring_color, 2.0)
			if state == State.WAITING_ORDER:
				draw_string(ThemeDB.fallback_font, bubble + Vector2(-1.5, 3), "!",
					HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
			else:
				draw_rect(Rect2(bubble - Vector2(2.5, 2.5), Vector2(5, 5)), order.color)
		State.ORDERING:
			draw_string(ThemeDB.fallback_font, bubble + Vector2(-6, 3), "...",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
		State.EATING:
			draw_rect(Rect2(Vector2(-3, 12), Vector2(6, 4)), order.color)
