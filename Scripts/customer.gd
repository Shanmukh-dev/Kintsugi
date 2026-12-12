class_name Customer
extends Node2D
## One customer: walks in, waits for the waiter, orders, waits for food, eats,
## pays and leaves. Two patience timers drive the pressure, and a bow buys time.
## Regulars (type is a RegularData) can be Remembered after a couple of visits.

signal left_table(customer: Customer, ate: bool)

enum State { ARRIVING, WAITING_ORDER, ORDERING, WAITING_FOOD, EATING, LEAVING }
enum Mood { CONTENT, RESTLESS, UPSET }

## Seconds to wait for the waiter after sitting down (before multipliers).
const ORDER_PATIENCE: float = 10.0
## Seconds to wait for food after ordering (before multipliers).
const FOOD_PATIENCE: float = 18.0
const TAKE_ORDER_TIME: float = 0.5
## A bow restores this share of full patience, once per mood step.
const BOW_RESTORE: float = 0.3
const WALK_SPEED: float = 70.0
## Tip as a share of the price, by mood at delivery.
const TIPS: Array[float] = [0.3, 0.1, 0.0]
## Extra tip share when the player remembered a regular's usual order.
const REMEMBER_TIP_BONUS: float = 0.2
const BARK_TIME: float = 2.5
const MOOD_COLORS: Array[Color] = [Color(0.45, 0.8, 0.45), Color(0.95, 0.8, 0.3), Color(0.9, 0.35, 0.3)]

var type: CustomerType
var order: DishData
var table: Table
var exit_position: Vector2
var state: State = State.ARRIVING
var patience: float = 0.0
var patience_max: float = 1.0
## Set by the DayDirector: day, adaptive difficulty and player's patience bonus combined.
var patience_scale: float = 1.0
## False on the last day and in Story mode: patience never runs out.
var timers_enabled: bool = true
## Story extras from a ScriptedVisit.
var order_dialogue: String = ""
var bark_on_delivery: String = ""
var was_remembered: bool = false

var _bowed_moods: Dictionary = {}
var _bow_flash: float = 0.0
var _bark_text: String = ""
var _bark_time: float = 0.0


## Call before adding to the tree.
func setup(customer_type: CustomerType, dish: DishData, start_position: Vector2, target_table: Table) -> void:
	type = customer_type
	order = dish
	position = start_position
	exit_position = start_position
	table = target_table


func is_regular() -> bool:
	return type is RegularData


func _ready() -> void:
	add_to_group("customers")
	_walk_to(table.seat.global_position, _start_waiting_for_order)


func _process(delta: float) -> void:
	if _bow_flash > 0.0:
		_bow_flash -= delta
	if _bark_time > 0.0:
		_bark_time -= delta
	if timers_enabled and (state == State.WAITING_ORDER or state == State.WAITING_FOOD):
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


func say(text: String) -> void:
	if text.is_empty():
		return
	_bark_text = text
	_bark_time = BARK_TIME
	Events.bark.emit(self, text)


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
			if can_be_remembered(_player):
				return "Take order  (R: the usual)"
			return "Take order"
		State.WAITING_FOOD:
			return "Serve %s" % order.display_name
	return ""


func serve(player: Player) -> void:
	if state == State.WAITING_ORDER:
		state = State.ORDERING
		if order_dialogue.is_empty() or get_tree().get_nodes_in_group("dialogue_overlay").is_empty():
			await get_tree().create_timer(TAKE_ORDER_TIME).timeout
		else:
			Events.dialogue_requested.emit(order_dialogue)
			await Events.dialogue_overlay_finished
		if state != State.ORDERING:
			return
		_send_order()
	elif state == State.WAITING_FOOD:
		var dish := player.take_dish_for_table(table.table_id)
		if dish:
			Events.dish_delivered.emit(table.table_id, dish)
			_on_delivered()


## Remember (R): a known regular's usual goes straight to the kitchen, no waiting.
func can_be_remembered(_player: Player) -> bool:
	return state == State.WAITING_ORDER and is_regular() and order_dialogue.is_empty() \
		and GameState.knows_regular(type as RegularData)


func remember(_player: Player) -> void:
	if not can_be_remembered(_player):
		return
	var regular := type as RegularData
	if regular.usual:
		order = regular.usual
	was_remembered = true
	say(regular.remembered_line)
	Events.regular_remembered.emit(regular.id)
	_send_order()


func can_be_bowed_to(_player: Player) -> bool:
	var waiting := state == State.WAITING_ORDER or state == State.WAITING_FOOD
	return timers_enabled and waiting and not _bowed_moods.has(mood())


func receive_bow(_player: Player) -> void:
	if not can_be_bowed_to(_player):
		return
	_bowed_moods[mood()] = true
	patience = minf(patience + patience_max * BOW_RESTORE, patience_max)
	_bow_flash = 0.4


# --- Internal ----------------------------------------------------------------

func _send_order() -> void:
	_start_patience(FOOD_PATIENCE)
	state = State.WAITING_FOOD
	Events.order_taken.emit(table.table_id, order)


func _start_patience(base_seconds: float) -> void:
	patience_max = base_seconds * type.patience_mult * patience_scale
	patience = patience_max
	_bowed_moods.clear()


func _start_waiting_for_order() -> void:
	_start_patience(ORDER_PATIENCE)
	state = State.WAITING_ORDER


func _on_delivered() -> void:
	var mood_at_delivery := mood()
	state = State.EATING
	if not bark_on_delivery.is_empty():
		say(bark_on_delivery)
	elif is_regular() and not (type as RegularData).lines.is_empty():
		say(Array((type as RegularData).lines).pick_random())
	await get_tree().create_timer(type.eat_time).timeout
	var price := roundi(order.price * type.pay_mult)
	var tip_share: float = TIPS[mood_at_delivery] + (REMEMBER_TIP_BONUS if was_remembered else 0.0)
	var tip := roundi(price * tip_share)
	GameState.add_money(price + tip)
	if is_regular():
		GameState.record_regular_visit(type.id)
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
	if is_regular():
		draw_circle(Vector2(0, -24), 1.5, Color(1, 0.85, 0.3))  # Regulars get a little star.

	var bubble := Vector2(0, -32)
	match state:
		State.WAITING_ORDER, State.WAITING_FOOD:
			var ratio := patience / patience_max if timers_enabled else 1.0
			var ring_color: Color = Color.WHITE if _bow_flash > 0.0 else MOOD_COLORS[mood() if timers_enabled else 0]
			draw_circle(bubble, 6.0, Color(0, 0, 0, 0.5))
			draw_arc(bubble, 6.0, -PI / 2.0, -PI / 2.0 + TAU * ratio, 20, ring_color, 2.0)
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

	if _bark_time > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(-60, -44), _bark_text,
			HORIZONTAL_ALIGNMENT_CENTER, 120, 8, Color(1, 1, 0.85))
