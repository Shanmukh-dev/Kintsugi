class_name DayDirector
extends Node
## Runs one working day: the clock, customer arrivals from the DayData curve,
## scripted story visits, running kids, puddles, adaptive difficulty, closing time,
## and the end-of-day summary that the ledger screen shows.
##
## Lives in every level scene. GameFlow sets day_data before the level enters the
## tree; when a level is run on its own (F6) it loads fallback_day_path instead.

## How far adaptive difficulty may go (see the design doc).
const MAX_EASE: float = 0.2
const MAX_PUSH: float = 0.15
const ADAPT_WINDOW: int = 10
const ADAPT_STEP: float = 0.04
## Extra seconds before the next arrival after two customers leave in a row.
const BREATHER_SECONDS: float = 5.0

@export var day_data: DayData
## Used when the level is run directly (F6) without GameFlow.
@export_file("*.tres") var fallback_day_path: String = "res://Data/days/ch1_day1.tres"
@export var customer_scene: PackedScene = preload("res://Prefabs/customer.tscn")
@export var kid_scene: PackedScene = preload("res://Prefabs/kid.tscn")
@export var puddle_scene: PackedScene = preload("res://Prefabs/puddle.tscn")
## Where customers and kids walk in from and leave to.
@export var entrance: Marker2D
## Customers and kids are added here (the y-sorted World node).
@export var customers_root: Node2D
## Puddles are added here (a node drawn above the floor, below the World).
@export var decals_root: Node2D
## The floor area where kids run around.
@export var play_area: Rect2 = Rect2(90, 100, 460, 230)
## Speeds the whole day up (tests use this). 1 = normal.
@export_range(0.1, 50.0) var time_scale: float = 1.0

var elapsed: float = 0.0
var is_open: bool = false
var is_finished: bool = false

## Adaptive difficulty: ease adds patience and slows arrivals when the player
## struggles; push adds arrivals when they are cruising.
var ease: float = 0.0
var push: float = 0.0

var _spawn_budget: float = 0.0
var _breather: float = 0.0
var _recent_outcomes: Array[bool] = []
var _unhappy_streak: int = 0
var _pending_scripted: Array[ScriptedVisit] = []
var _last_minute: int = -1

# Counters for the summary.
var _tips: int = 0
var _remembered: int = 0
var _spills: int = 0
var _served: int = 0
var _left: int = 0


func _ready() -> void:
	if day_data == null:
		day_data = load(fallback_day_path)
	Events.customer_paid.connect(func(_t: int, _amount: int, tip: int) -> void: _tips += tip)
	Events.customer_left.connect(_on_customer_left)
	Events.regular_remembered.connect(func(_id: StringName) -> void: _remembered += 1)
	Events.spill.connect(_on_spill)
	_start_day.call_deferred()


func _start_day() -> void:
	GameState.start_day()
	_pending_scripted = day_data.scripted.duplicate()
	_pending_scripted.sort_custom(func(a: ScriptedVisit, b: ScriptedVisit) -> bool: return a.at_fraction < b.at_fraction)
	for player in get_tree().get_nodes_in_group("player"):
		(player as Player).tray_capacity = day_data.tray_capacity
	is_open = true
	Events.day_started.emit(day_data)


func _process(delta: float) -> void:
	if is_finished or not is_open and elapsed == 0.0:
		return
	delta *= time_scale
	elapsed += delta
	var fraction := clampf(elapsed / day_data.duration, 0.0, 1.0)
	_update_clock(fraction)

	if is_open:
		_spawn_scripted(fraction)
		_spawn_regular_flow(fraction, delta)
		_maybe_spawn_kid(delta)
		var script_done := _pending_scripted.is_empty() or not day_data.wait_for_scripted
		if elapsed >= day_data.duration and script_done:
			is_open = false
			Events.day_closing.emit()
	elif get_tree().get_nodes_in_group("customers").is_empty():
		_finish()


# --- Arrivals --------------------------------------------------------------------

func _spawn_regular_flow(fraction: float, delta: float) -> void:
	if day_data.arrivals == null or (day_data.customer_types.is_empty() and day_data.regulars.is_empty()):
		return
	if _breather > 0.0:
		_breather -= delta
		return
	var per_minute := day_data.arrivals.sample(fraction) * (1.0 - ease * 0.75 + push)
	_spawn_budget += per_minute / 60.0 * delta
	if _spawn_budget < 1.0:
		return
	var table := _free_table(0)
	if table == null:
		_spawn_budget = minf(_spawn_budget, 1.0)  # Wait for a table; don't pile up arrivals.
		return
	_spawn_budget -= 1.0
	var regular := _pick_regular()
	if regular:
		spawn_at(table, regular.usual, regular)
	else:
		spawn_at(table)


func _pick_regular() -> RegularData:
	if day_data.regulars.is_empty():
		return null
	var chance := day_data.regular_chance
	if day_data.customer_types.is_empty():
		chance = 1.0
	if push > 0.05:
		chance += 0.1  # Cruising players get a bonus regular (bigger tips).
	if randf() >= chance:
		return null
	# Don't seat a regular who is already here.
	var present := {}
	for c in get_tree().get_nodes_in_group("customers"):
		present[(c as Customer).type] = true
	var options := day_data.regulars.filter(func(r: RegularData) -> bool: return not present.has(r))
	return options.pick_random() if not options.is_empty() else null


func _spawn_scripted(fraction: float) -> void:
	while not _pending_scripted.is_empty() and _pending_scripted[0].at_fraction <= fraction:
		var visit: ScriptedVisit = _pending_scripted[0]
		var table := _free_table(visit.table_id)
		if table == null:
			return  # Try again next frame once a table frees up.
		_pending_scripted.pop_front()
		var customer := spawn_at(table, visit.dish if visit.dish else visit.regular.usual, visit.regular)
		customer.order_dialogue = visit.order_dialogue
		customer.bark_on_delivery = visit.bark


func _free_table(preferred_id: int) -> Table:
	var free: Array = get_tree().get_nodes_in_group("tables").filter(func(t: Table) -> bool: return t.is_free())
	if free.is_empty():
		return null
	if preferred_id > 0:
		for t in free:
			if (t as Table).table_id == preferred_id:
				return t
	return free.pick_random()


## Seats a customer at this table. regular may be null; dish null = random from the menu.
func spawn_at(table: Table, dish: DishData = null, regular: RegularData = null) -> Customer:
	var customer: Customer = customer_scene.instantiate()
	var customer_type: CustomerType = regular if regular else day_data.customer_types.pick_random()
	var order: DishData = dish if dish else day_data.menu.pick_random()
	customer.setup(customer_type, order, entrance.global_position, table)
	customer.patience_scale = day_data.patience_mult * (1.0 + ease + GameState.patience_bonus)
	customer.timers_enabled = day_data.timers_enabled and not GameState.story_mode
	table.seat_customer(customer)
	customers_root.add_child(customer)
	return customer


func _maybe_spawn_kid(delta: float) -> void:
	if day_data.max_kids <= 0 or get_tree().get_nodes_in_group("kids").size() >= day_data.max_kids:
		return
	if randf() < day_data.kid_chance_per_second * delta:
		var kid: Kid = kid_scene.instantiate()
		kid.position = entrance.global_position
		kid.exit_position = entrance.global_position
		kid.area = play_area
		customers_root.add_child(kid)


# --- Reactions -------------------------------------------------------------------

func _on_customer_left(_table_id: int, happy: bool, _reason: StringName) -> void:
	if happy:
		_served += 1
		_unhappy_streak = 0
	else:
		_left += 1
		_unhappy_streak += 1
		if _unhappy_streak >= 2:
			_breather = BREATHER_SECONDS
			_unhappy_streak = 0
	_recent_outcomes.append(happy)
	if _recent_outcomes.size() > ADAPT_WINDOW:
		_recent_outcomes.pop_front()
	_adapt()


## Nudges difficulty for the NEXT customers only. Small steps, clamped.
func _adapt() -> void:
	if _recent_outcomes.size() < 4:
		return
	var happy_share := _recent_outcomes.count(true) / float(_recent_outcomes.size())
	if happy_share < 0.6:
		push = maxf(push - ADAPT_STEP, 0.0)
		if push == 0.0:
			ease = minf(ease + ADAPT_STEP, MAX_EASE)
	elif happy_share > 0.9:
		ease = maxf(ease - ADAPT_STEP, 0.0)
		if ease == 0.0:
			push = minf(push + ADAPT_STEP, MAX_PUSH)


func _on_spill(_table_id: int, _dish: DishData, at: Vector2) -> void:
	_spills += 1
	if puddle_scene and decals_root:
		var puddle: Node2D = puddle_scene.instantiate()
		puddle.position = at
		decals_root.add_child(puddle)


# --- Clock and closing -------------------------------------------------------------

func _update_clock(fraction: float) -> void:
	var total_minutes := day_data.open_hour * 60 + int(fraction * (day_data.close_hour - day_data.open_hour) * 60)
	if total_minutes != _last_minute:
		_last_minute = total_minutes
		Events.clock_changed.emit(total_minutes / 60, total_minutes % 60)


func _finish() -> void:
	is_finished = true
	var summary := build_summary()
	GameState.end_day(summary.daily_target)
	summary.offer_slower = GameState.should_offer_slower()
	Events.day_ended.emit(summary)


## Everything the ledger needs. Keys:
## title, money, tips, served, left, remembered, spills, reasons (Dictionary),
## lanterns (1-3), hint (Haru's tip), jar, jar_goal, daily_target, short_by,
## offer_slower (bool), story_mode (bool), ease, push.
func build_summary() -> Dictionary:
	var chapter := GameFlow.current_chapter() if GameFlow.is_running() else null
	var jar_goal := chapter.jar_goal if chapter else 0
	var day_count := chapter.days.size() if chapter else 1
	var daily_target := ceili(jar_goal / float(maxi(day_count, 1))) if jar_goal > 0 else 0
	var summary := {
		"title": day_data.title,
		"money": GameState.money_today,
		"tips": _tips,
		"served": _served,
		"left": _left,
		"remembered": _remembered,
		"spills": _spills,
		"reasons": GameState.leave_reasons.duplicate(),
		"lanterns": Haru.lanterns(_served, _left),
		"jar": GameState.chapter_jar + GameState.money_today,
		"jar_goal": jar_goal,
		"daily_target": daily_target,
		"short_by": maxi(daily_target - GameState.money_today, 0) if not GameState.story_mode else 0,
		"story_mode": GameState.story_mode,
		"ease": ease,
		"push": push,
	}
	summary.hint = Haru.end_of_day_tip(summary)
	summary.offer_slower = false
	return summary
