extends Node
## Automated play-through of layers 1-4. Run from the project folder:
##   godot --headless --path . res://tools/test_runner.tscn
## It serves customers end to end by pressing the real keys, then checks
## patience, bowing, drinks and walk-outs. Prints PASS/FAIL per check.

var failures: int = 0
var scene: Node
var player: Player
var kitchen: Kitchen
var drinks: DrinkStation
var wash: WashTub
var spawner: TestSpawner
var component: Node
var gs: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	gs = GameState
	scene = load("res://Scenes/main.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	player = scene.get_node("World/Player")
	kitchen = scene.get_node("World/Kitchen")
	drinks = scene.get_node("World/DrinkStation")
	wash = scene.get_node("World/WashTub")
	spawner = scene.get_node("CustomerSpawner")
	component = player.get_node("InteractingComponent")
	spawner.set_process(false)  # We spawn by hand.
	var t1: Table = scene.get_node("World/Table1")
	var t2: Table = scene.get_node("World/Table2")
	var curry: DishData = load("res://Data/dishes/curry.tres")
	var tea: DishData = load("res://Data/dishes/barley_tea.tres")

	# 1. Full loop for food, using the real E key.
	var c1 := spawner.spawn_at(t1, curry)
	_check("customer starts arriving", c1.state == Customer.State.ARRIVING)
	await _wait_until(func() -> bool: return c1.state == Customer.State.WAITING_ORDER, 15.0)
	_check("customer sits and waits for order", c1.state == Customer.State.WAITING_ORDER)
	await _walk_to(t1.global_position + Vector2(0, 26))
	_check("prompt says Take order", component.get_target() != null and component.get_target().prompt_for(player) == "Take order")
	await _press("ClickInteract")
	await _wait_until(func() -> bool: return c1.state == Customer.State.WAITING_FOOD, 3.0)
	_check("order taken with E", c1.state == Customer.State.WAITING_FOOD)
	_check("player frozen while ordering is over", not player.is_busy)
	await _wait_until(func() -> bool: return kitchen.pass_plates.size() == 1, 10.0)
	_check("kitchen cooked curry onto the pass", kitchen.pass_plates.size() == 1)
	await _walk_to(kitchen.global_position + Vector2(0, 44))
	await _press("ClickInteract")
	await _wait_until(func() -> bool: return player.has_dish_for_table(1), 2.0)
	_check("picked up plate for table 1", player.has_dish_for_table(1))
	await _walk_to(t1.global_position + Vector2(0, 26))
	_check("prompt says Serve Curry rice", component.get_target() != null and component.get_target().prompt_for(player) == "Serve Curry rice")
	await _press("ClickInteract")
	await _wait_until(func() -> bool: return c1.state == Customer.State.EATING, 2.0)
	_check("delivered, customer eating", c1.state == Customer.State.EATING)
	await _wait_until(func() -> bool: return gs.money_today > 0, 15.0)
	_check("customer paid (got %d; price x type, plus tip)" % gs.money_today, gs.money_today >= 480)
	await _wait_until(func() -> bool: return t1.state == Table.State.DIRTY, 2.0)
	_check("table is dirty after eating", t1.state == Table.State.DIRTY)
	await _press("ClickInteract")
	await _wait_until(func() -> bool: return player.has_dirty(), 2.0)
	_check("cleared the table", player.has_dirty() and t1.state == Table.State.FREE)
	await _walk_to(wash.global_position + Vector2(0, 32))
	await _press("ClickInteract")
	await _wait_until(func() -> bool: return not player.has_dirty(), 2.0)
	_check("dropped dishes in the wash tub", not player.has_dirty())
	_check("served count is 1", gs.served_happy == 1)

	# 2. Drinks: poured by the player.
	var c2 := spawner.spawn_at(t2, tea)
	await _wait_until(func() -> bool: return c2.state == Customer.State.WAITING_ORDER, 15.0)
	await _walk_to(t2.global_position + Vector2(0, 26))
	await _press("ClickInteract")
	await _wait_until(func() -> bool: return c2.state == Customer.State.WAITING_FOOD, 3.0)
	_check("tea order went to the drinks station", drinks.pending.size() == 1 and kitchen.queue.is_empty() and kitchen.cooking.is_empty())
	await _walk_to(drinks.global_position + Vector2(0, 32))
	await _press("ClickInteract")
	await _wait_until(func() -> bool: return player.has_dish_for_table(2), 4.0)
	_check("poured tea", player.has_dish_for_table(2))
	await _walk_to(t2.global_position + Vector2(0, 26))
	await _press("ClickInteract")
	await _wait_until(func() -> bool: return c2.state == Customer.State.EATING, 2.0)
	_check("tea delivered", c2.state == Customer.State.EATING)

	# 3. Bow restores patience once per mood step.
	var c3 := spawner.spawn_at(t1, curry)
	await _wait_until(func() -> bool: return c3.state == Customer.State.WAITING_ORDER, 15.0)
	await _walk_to(t1.global_position + Vector2(0, 26))
	await get_tree().create_timer(1.0).timeout
	var before := c3.patience
	var mood_before := c3.mood()
	await _press("Bow")
	_check("bow restored patience (%.1f -> %.1f)" % [before, c3.patience], c3.patience > before + 1.0)
	_check("that mood's bow is used up", c3._bowed_moods.has(mood_before))
	var drained := c3.patience_max * 0.1
	c3.patience = maxf(c3.patience - drained, 0.5)
	if c3.mood() == mood_before:
		_check("second bow in same mood does nothing", not c3.can_be_bowed_to(player))

	# 4. Walk-out: nobody takes the order.
	await _walk_to(Vector2(320, 320))
	var left_before: int = gs.left_unhappy
	await _wait_until(func() -> bool: return c3.state == Customer.State.LEAVING, 30.0)
	_check("impatient customer left", c3.state == Customer.State.LEAVING)
	_check("counted as left unhappy", gs.left_unhappy == left_before + 1)
	_check("reason recorded as order", gs.leave_reasons.get(&"order", 0) >= 1)
	_check("table free again (not dirty)", t1.state == Table.State.FREE)

	# 5. Food in hand for someone who walked out turns into dirty dishes.
	var c4 := spawner.spawn_at(t1, load("res://Data/dishes/onigiri.tres"))
	await _wait_until(func() -> bool: return c4.state == Customer.State.WAITING_ORDER, 15.0)
	await _walk_to(t1.global_position + Vector2(0, 26))
	await _press("ClickInteract")
	await _wait_until(func() -> bool: return kitchen.pass_plates.size() == 1, 10.0)
	await _walk_to(kitchen.global_position + Vector2(0, 44))
	await _press("ClickInteract")
	await _wait_until(func() -> bool: return player.has_dish_for_table(1), 2.0)
	await _wait_until(func() -> bool: return c4.state == Customer.State.LEAVING, 40.0)
	_check("waiting-for-food customer eventually left", c4.state == Customer.State.LEAVING)
	_check("their plate became dirty dishes", player.has_dirty() and not player.has_dish_for_table(1))

	# 6. The spawner fills free tables on its own.
	spawner.set_process(true)
	await get_tree().create_timer(6.0).timeout
	_check("spawner seated customers", get_tree().get_nodes_in_group("customers").size() >= 1)

	print("\n%s: %d check(s) failed" % ["FAIL" if failures else "ALL PASSED", failures])
	get_tree().quit(1 if failures else 0)


func _check(label: String, ok: bool) -> void:
	print(("  PASS  " if ok else "  FAIL  ") + label)
	if not ok:
		failures += 1


func _wait_until(condition: Callable, timeout: float) -> void:
	var start := Time.get_ticks_msec()
	while not condition.call() and Time.get_ticks_msec() - start < timeout * 1000.0:
		await get_tree().process_frame


## Walks the player to a point using the real movement keys, going around
## tables through the open lane at the bottom of the room.
func _walk_to(target: Vector2) -> void:
	const LANE_Y := 320.0
	if absf(player.global_position.x - target.x) > 8.0:
		await _walk_straight(Vector2(player.global_position.x, LANE_Y))
		await _walk_straight(Vector2(target.x, LANE_Y))
	await _walk_straight(target)


func _walk_straight(target: Vector2) -> void:
	var start := Time.get_ticks_msec()
	while player.global_position.distance_to(target) > 4.0 and Time.get_ticks_msec() - start < 8000:
		var direction := player.global_position.direction_to(target)
		_set_action("Right", direction.x > 0.3)
		_set_action("Left", direction.x < -0.3)
		_set_action("Down", direction.y > 0.3)
		_set_action("Up", direction.y < -0.3)
		await get_tree().physics_frame
	for action in ["Right", "Left", "Down", "Up"]:
		_set_action(action, false)
	for i in 10:
		await get_tree().physics_frame  # Let it stop and let the areas update.
	if player.global_position.distance_to(target) > 6.0:
		print("  note: could not reach %s, stopped at %s" % [target, player.global_position])


func _set_action(action: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame
